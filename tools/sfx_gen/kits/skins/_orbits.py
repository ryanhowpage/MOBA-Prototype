"""What the five Orbits Flagship skins share. Every form adds files of its own
and a skin may weigh 1.5 MB, so their rooms are short."""
import studio
from studio import cut, n_of, SR

## How much of the room is heard after the sound itself, in seconds.
TAIL = {"tight": 0.06, "deck": 0.14, "cave": 0.22, "hangar": 0.3}


def room(r, x, kind="deck", wet=None):
    """studio.room, with its tail faded out early."""
    y = studio.room(r, x, kind, wet)
    tail = TAIL[kind]
    return cut(y, min(len(y), len(x) + n_of(tail)) / SR, tail + 0.12)
