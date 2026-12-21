package backend;

/** Predicts the position reported to external media controls. */
class MediaPlaybackClock
{
  /**
   * Interpolate between engine updates and resynchronize after a seek.
   * @param enginePosition Current engine position in milliseconds.
   * @param lastPosition Previously reported position in milliseconds.
   * @param elapsedMs Time since the last report in milliseconds.
   * @param rate Actual audio playback rate.
   * @return Position to report in milliseconds.
   */
  public static function position(enginePosition:Float, lastPosition:Float, elapsedMs:Float, rate:Float):Float
  {
    final base = Math.max(0, enginePosition);
    final predicted = lastPosition + elapsedMs * rate;
    return rate != 0 && Math.abs(base - predicted) < 800 ? predicted : base;
  }
}
