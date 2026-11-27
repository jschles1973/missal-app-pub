"""Mark each line aloud, silent (said secretly) or sung, by the rules in rules/*.yaml."""


def tag(tlm, of, tlm_rules, of_rules):
    """Set `voice` on every line of the two Masses, in place. Returns who set what, for the report."""
    return tlm_rules.tag_voice(tlm), of_rules.tag_voice(of)
