import backend.MediaPlaybackClock;

/** Regression coverage for the position sent to Android media controls. */
class MediaPlaybackClockSpec
{
  /** Check a position against an expected millisecond value. */
  static function expect(actual:Float, expected:Float):Void
  {
    if (!Math.isFinite(actual) || Math.abs(actual - expected) > 0.001)
      throw 'Expected $expected, got $actual';
  }

  /** Check rate changes, seeks and countdown positions. */
  static function main():Void
  {
    expect(MediaPlaybackClock.position(1200, 1000, 100, 2), 1200);
    expect(MediaPlaybackClock.position(1050, 1000, 100, 0.5), 1050);
    expect(MediaPlaybackClock.position(1100, 1000, 100, 0), 1100);
    expect(MediaPlaybackClock.position(9000, 1000, 100, 1), 9000);
    expect(MediaPlaybackClock.position(100, 9000, 100, 1), 100);
    expect(MediaPlaybackClock.position(-500, 0, 0, 1), 0);
    expect(MediaPlaybackClock.position(1800, 900, 100, 1), 1800);
  }
}
