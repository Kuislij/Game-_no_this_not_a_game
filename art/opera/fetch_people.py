"""Fetch the CC0 character data used in company.py. Run with Python + requests.

The full archive is not required. These downloads are kept in the same local
cache as the stadium art. No game runtime code uses the network.
"""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / 'art/stands'))
from mh_assets import Pack, fetch


def prepare():
    fetch()
    assets = Pack("makehuman_system_assets")
    for suit in ("male_elegantsuit01", "female_elegantsuit01"):
        for suffix in (".obj", ".mhclo", "_diffuse.png"):
            assets.get(f"clothes/{suit}/{suit}{suffix}")


if __name__ == "__main__":
    prepare()
