class Parser:
    def __init__(self, config):
        self.config = config

    def parse_token(self, raw):
        token = raw.strip()
        if not token:
            return None
        return self._classify(token)

    def _classify(self, token):
        return {"type": "unknown", "value": token}

def validate_input(data):
    if not data:
        raise ValueError("empty")
    return True
