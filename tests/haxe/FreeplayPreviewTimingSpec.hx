import backend.FreeplayPreviewTiming;

/** Verify preview delay, duration and selection resets. */
class FreeplayPreviewTimingSpec
{
  /** Assert the expected playback action. */
  static function expect(actual:Int, expected:Int):Void
  {
    if (actual != expected) throw 'Expected action $expected, got $actual';
  }

  /** Exercise preview timing at different frame rates. */
  static function main():Void
  {
    final timing = new FreeplayPreviewTiming();
    expect(timing.update(0.5, 10), FreeplayPreviewTiming.WAIT);
    timing.reset();
    expect(timing.update(0.5, 10), FreeplayPreviewTiming.WAIT);
    expect(timing.update(0.25, 10), FreeplayPreviewTiming.START);
    expect(timing.update(9, 10), FreeplayPreviewTiming.WAIT);
    expect(timing.update(1, 10), FreeplayPreviewTiming.STOP);
    expect(timing.update(100, 10), FreeplayPreviewTiming.WAIT);
    timing.reset();
    expect(timing.update(1, 0), FreeplayPreviewTiming.START);
    expect(timing.update(0.5, 0), FreeplayPreviewTiming.WAIT);
    expect(timing.update(0.5, 0), FreeplayPreviewTiming.STOP);
  }
}
