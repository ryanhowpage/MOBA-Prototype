extends Node
## Godot RL Agents TCP subset. The lane scene owns the physics barrier.
const MAJOR_VERSION := "0"
const MINOR_VERSION := "7"
var stream: StreamPeerTCP
var _obs_space_training := []
var _action_space_training := []
var agents_training := []
var agents_training_policy_names := ["shared_policy", "shared_policy"]
var all_agents := []
var port: int

func _get_port() -> int:
	return port

func start(tcp_port: int, agents: Array) -> bool:
	port = tcp_port
	all_agents = agents
	agents_training = agents
	for agent in agents:
		_obs_space_training.append(agent.get_obs_space())
		_action_space_training.append(agent.get_action_space())
	if not connect_to_server():
		return false
	_handshake()
	_send_env_info()
	return true

func _handshake():
	print("performing handshake")

	var json_dict = _get_dict_json_message()
	assert(json_dict["type"] == "handshake")
	var major_version = json_dict["major_version"]
	var minor_version = json_dict["minor_version"]
	if major_version != MAJOR_VERSION:
		print("WARNING: major verison mismatch ", major_version, " ", MAJOR_VERSION)
	if minor_version != MINOR_VERSION:
		print("WARNING: minor verison mismatch ", minor_version, " ", MINOR_VERSION)

	print("handshake complete")


func _get_dict_json_message():
	# Block between decisions so Python wall time never advances the game.
	# Read the length here: get_string() invents one once the server is gone.
	var head := stream.get_data(4)
	if head[0] != OK:
		print("server disconnected status, closing")
		get_tree().quit()
		return null

	var message = stream.get_string(head[1].decode_u32(0))
	var json_data = JSON.parse_string(message)

	return json_data


func _send_dict_as_json_message(dict):
	stream.put_string(JSON.stringify(dict, "", false))


func _send_env_info():
	var json_dict = _get_dict_json_message()
	assert(json_dict["type"] == "env_info")

	var message = {
		"type": "env_info",
		"observation_space": _obs_space_training,
		"action_space": _action_space_training,
		"n_agents": len(agents_training),
		"agent_policy_names": agents_training_policy_names
	}
	_send_dict_as_json_message(message)


func connect_to_server():
	# LaneBridge listens before it starts Godot.
	stream = StreamPeerTCP.new()

	# "localhost" was not working on windows VM, had to use the IP
	var ip = "127.0.0.1"
	var port = _get_port()
	var connect = stream.connect_to_host(ip, port)
	stream.set_no_delay(true)  # TODO check if this improves performance or not
	stream.poll()
	# Fetch the status until it is either connected (2) or failed to connect (3)
	while stream.get_status() < 2:
		stream.poll()
	return stream.get_status() == 2

func _get_obs_from_agents(agents: Array = all_agents):
	var obs = []
	for agent in agents:
		obs.append(agent.get_obs())
	return obs


func _get_reward_from_agents(agents: Array = agents_training):
	var rewards = []
	for agent in agents:
		rewards.append(agent.get_reward())
		agent.zero_reward()
	return rewards


func _get_info_from_agents(agents: Array = all_agents):
	var info = []
	for agent in agents:
		info.append(agent.get_info())
	return info


func _get_done_from_agents(agents: Array = agents_training):
	var dones = []
	for agent in agents:
		var done = agent.get_done()
		if done:
			agent.set_done_false()
		dones.append(done)
	return dones


func _set_agent_actions(actions, agents: Array = all_agents):
	for i in range(len(actions)):
		agents[i].set_action(actions[i])
