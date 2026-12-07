"""The modern Mass Propers from the Roman Missal (2011 US edition), licensed text for the
of-ordinary-en pack only. How the import works is in README.md in this folder."""
from .builder import Builder, build, id_items  # noqa: F401
from .reader import Part, _preface_title, paragraphs  # noqa: F401
from .text import FILE, Line, SLOTS, clean_cite, fix_text, heading  # noqa: F401
from . import blessings  # noqa: F401
