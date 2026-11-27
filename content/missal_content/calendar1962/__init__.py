"""The 1962 calendar: which Mass is said on each date (task 2.1; R6.1), a port of
Divinum Officium's 1960 occurrence rules. See README.md in this folder."""
from .dates import VERSION_TAG, advent1, easter, getweek, sday  # noqa: F401
from .rows import days, extra_celebrations  # noqa: F401
