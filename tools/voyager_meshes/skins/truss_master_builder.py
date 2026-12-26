from skinkit import Skin


def build(b, form):
    s = Skin(b, __file__, form)
    s.body()
