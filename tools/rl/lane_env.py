"""Two physical agents, one Gymnasium learner. Opponents change only at reset."""
import atexit
import json
import os
import socket
import subprocess
import threading
from pathlib import Path

import gymnasium as gym
import numpy as np
from godot_rl.core.godot_env import GodotEnv

ROOT = Path(__file__).resolve().parents[2]


class Falling:
    """A learning rate that falls evenly from the start of a run to its end. Saved with the run."""
    def __init__(self, start, end):
        self.start, self.end = start, end

    def __call__(self, left):
        return self.end + (self.start - self.end) * left


def bind_local(listener, port, backlog=1):
    if os.name != "nt":
        # A just closed run leaves its port waiting on Linux. On Windows the
        # port is free at once, and this option would let two runs share it.
        listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    listener.bind(("127.0.0.1", port))
    listener.listen(backlog)


def hold_port(port):
    """Listen on a local port until this process ends. Raises OSError if another one holds it."""
    listener = socket.socket()
    try:
        # Parallel evaluations may all connect before the parent gets to accept.
        bind_local(listener, port, socket.SOMAXCONN)
    except OSError:
        listener.close()
        raise
    return listener


def exit_with(port):
    """End this process as soon as the job that started it is gone, however it ended."""
    parent = socket.create_connection(("127.0.0.1", port))

    def watch():
        try:
            parent.recv(1)
        except OSError:
            pass
        os._exit(3)
    threading.Thread(target=watch, daemon=True).start()


class LaneBridge(GodotEnv):
    def __init__(self, godot, port, matchup, minutes, reward=None):
        self.command = [godot, "--headless", "--fixed-fps", "30", "--path", str(ROOT),
                        "res://tests/rl_lane.tscn", "--", f"--rl-port={port}",
                        f"--matchup={matchup}", f"--episode-minutes={minutes}"]
        if reward:
            self.command.append(f"--reward={Path(reward).resolve()}")
        self.process = self.connection = None
        try:
            super().__init__(port=port)
        except BaseException:
            self.close()
            raise

    def _start_server(self):
        with socket.socket() as listener:
            bind_local(listener, self.port)
            listener.settimeout(30)
            self.process = subprocess.Popen(self.command, cwd=ROOT)
            connection, _ = listener.accept()
            connection.settimeout(60)
            connection.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
            return connection

    def _get_data(self):
        # The upstream reader loops on EOF when a worker exits mid-packet.
        def receive(n):
            data = bytearray()
            while len(data) < n:
                part = self.connection.recv(n - len(data))
                if not part:
                    raise EOFError("Lane process disconnected")
                data.extend(part)
            return data
        size = int.from_bytes(receive(4), "little")
        if not 0 < size <= 1_048_576:
            raise ValueError("Invalid lane response length")
        return receive(size).decode()

    def begin(self, seed, rule_team, reverse_matchup=False, matchup=None):
        message = {"type": "reset", "seed": seed, "rule_team": rule_team,
                   "reverse_matchup": reverse_matchup}
        if matchup is not None:
            message["matchup"] = matchup
        self._send_as_json(message)
        reply = self._get_json_dict()
        if reply["type"] != "reset":
            raise RuntimeError("Expected lane reset")
        return reply

    def close(self):
        atexit.unregister(self._close)
        if self.connection is not None:
            try:
                self._send_as_json({"type": "close"})
            except OSError:
                pass
            self.connection.close()
            self.connection = None
        if self.process is not None:
            try:
                self.process.wait(timeout=5)
            except subprocess.TimeoutExpired:
                self.process.kill()
                self.process.wait()
            self.process = None


def probabilities(policy, obs):
    x = (np.asarray(obs) - policy["mean"]) / policy["std"]
    for i, layer in enumerate(policy["layers"]):
        x = x @ layer["w"] + layer["b"]
        if i < len(policy["layers"]) - 1:
            x = np.maximum(x, 0)
    p = np.exp(x - x.max())
    return p / p.sum()


class LaneEnv(gym.Env):
    def __init__(self, godot, port, matchup, minutes, directory, warmup, workers, offset=0, rule_share=0.3,
                 focus=(), reward=None):
        self.randomize_sides = isinstance(matchup, str)
        self.matchups = (matchup,) if self.randomize_sides else tuple(matchup)
        if not self.matchups or not 0 <= rule_share <= 1:
            raise ValueError("Expected at least one matchup and a rule share between 0 and 1")
        self.rule_share = rule_share
        self.bridge = LaneBridge(godot, port, self.matchups[0], minutes, reward)
        self.focus = frozenset(focus)
        self.directory = Path(directory)
        self.warmup = warmup
        self.workers = workers
        self.steps = offset
        self.action_space = self.bridge.action_spaces[0]["order"]
        shape = self.bridge.observation_space["obs"].shape
        self.observation_space = gym.spaces.Box(-np.inf, np.inf, shape, np.float32)
        self.schema = None

    def reset(self, *, seed=None, options=None):
        super().reset(seed=seed)
        self.side = int(self.np_random.integers(2))
        self.opponent = None
        if self.steps >= self.warmup and self.np_random.random() >= self.rule_share:
            pool = sorted(self.directory.glob("snapshot-*.json"))[-8:]
            if pool:
                path = pool[int(self.np_random.integers(len(pool)))]
                try:
                    self.opponent = json.loads(path.read_text(encoding="utf8"))
                except FileNotFoundError:
                    # A concurrent publication may retire the oldest snapshot.
                    self.opponent = json.loads(pool[-1].read_text(encoding="utf8"))
        # Assign the Voyager pair independently of the learner's seat. Even a
        # fixed two-Voyager training matchup now exercises all four assignments.
        reverse_matchup = self.randomize_sides and bool(self.np_random.integers(2))
        matchups = self.matchups
        # Half of the episodes give the learner one of the Voyagers in focus.
        if self.focus and self.np_random.random() < 0.5:
            matchups = [m for m in matchups if m.split(",")[self.side] in self.focus]
        matchup = matchups[int(self.np_random.integers(len(matchups)))]
        opponent_side = 1 - self.side
        response = self.bridge.begin(int(self.np_random.integers(2**31)),
                                     opponent_side if self.opponent is None else -1,
                                     reverse_matchup=reverse_matchup, matchup=matchup)
        self.schema = {k: response[k] for k in ("actions", "obs_names")}
        if self.opponent is not None:
            if any(self.opponent[k] != v for k, v in self.schema.items()):
                raise ValueError("Opponent schema does not match this build")
            for layer in self.opponent["layers"]:
                for key in ("w", "b"):
                    layer[key] = np.asarray(layer[key])
        info = {"learner_side": self.side, "opponent_side": opponent_side, "reverse_matchup": reverse_matchup,
                "matchup": matchup}
        return self._observe(response["obs"]), info

    def _observe(self, rows):
        self.other_obs = rows[1 - self.side]["obs"]
        return np.asarray(rows[self.side]["obs"], dtype=np.float32)

    def step(self, action):
        orders = [[0], [0]]
        orders[self.side][0] = int(action)
        if self.opponent is not None:
            p = probabilities(self.opponent, self.other_obs)
            orders[1 - self.side][0] = int(self.np_random.choice(len(p), p=p))
        obs, reward, done, _, info = self.bridge.step(orders, order_ij=True)
        self.steps += self.workers
        i = self.side
        timeout = info[i]["reason"] == "time"
        return self._observe(obs), float(reward[i]), done[i] and not timeout, timeout, info[i]

    def close(self):
        self.bridge.close()
