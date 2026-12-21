package backend;

/** Synchronizes the gameplay clock with the audio position in milliseconds. */
class SongClock
{
  /**
   * Advance the clock and smooth its difference from the audio clock.
   * @param position Current song position in milliseconds.
   * @param elapsed Frame duration in seconds.
   * @param rate Playback rate.
   * @param audioPosition Audio position including the timing offset, in milliseconds.
   * @return Corrected song position in milliseconds.
   */
  public static function synchronize(position:Float, elapsed:Float, rate:Float, audioPosition:Float):Float
  {
    final advanced = position + elapsed * 1000 * rate;
    final corrected = audioPosition + (advanced - audioPosition) * Math.exp(-elapsed * 5);
    final difference = audioPosition - corrected;
    if (Math.abs(difference) > 1000 * Math.max(rate, 1))
      return corrected + Math.max(-1000, Math.min(1000, difference));
    return corrected;
  }
}
