"""Regression for the branded loading screen: keep Godot's real loader controls."""
import unittest
from package_godot_web import inject_brand, inject_loader

SHELL = """<!DOCTYPE html><html><head><title>Borrowed Seconds 3D</title></head>
<body><canvas id="canvas"></canvas><div id="status">
<img id="status-splash" src="index.png"><progress id="status-progress"></progress>
<div id="status-notice"></div></div><script src="index.js"></script></body></html>"""

class LoadingScreenTests(unittest.TestCase):
    def test_brand_retains_engine_controls(self):
        out = inject_brand(inject_loader(SHELL))
        for name in ("canvas", "status", "status-splash", "status-progress", "status-notice", "bs-ledger-style"):
            self.assertEqual(out.count(f'id="{name}"'), 1)
        self.assertIn('aria-label="Loading game data"', out)
        self.assertIn("Clock Tower / Civil Time Network", out)
        self.assertIn("border-radius: 30px", out)
        self.assertIn("SpaceGrotesk-500.ttf", out)
        self.assertIn("Oxanium-600.ttf", out)
        self.assertLess(out.index('chunk-loader.js'), out.index('src="index.js"'))

    def test_rejects_unknown_or_already_branded_template(self):
        with self.assertRaises(ValueError):
            inject_brand("<html></html>")
        with self.assertRaises(ValueError):
            inject_brand(inject_brand(SHELL))

if __name__ == "__main__":
    unittest.main()
