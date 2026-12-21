package backend;

/** Tracks the delay and duration of one automatic preview per selection. */
class FreeplayPreviewTiming
{
  /** No playback change is needed. */
  public static inline final WAIT:Int = 0;
  /** Begin the preview. */
  public static inline final START:Int = 1;
  /** End the preview. */
  public static inline final STOP:Int = 2;
  /** Seconds before starting a preview. */
  public static inline final DELAY:Float = 0.75;
  /** Elapsed seconds in the current selection. */
  var idle:Float = 0;
  /** Elapsed seconds since preview start. */
  var played:Float = 0;
  /** Whether this selection has already started a preview. */
  var started:Bool = false;
  /** Whether the preview has reached its duration. */
  var finished:Bool = false;

  /** Create a timer for a new selection. */
  public function new() {}

  /** Re-arm the timer after changing selection. */
  public function reset():Void
  {
    idle = 0;
    played = 0;
    started = false;
    finished = false;
  }

  /**
   * Advance the timer and return the required playback action.
   * @param elapsed Frame duration in seconds.
   * @param duration Requested preview duration in seconds.
   * @return WAIT, START or STOP.
   */
  public function update(elapsed:Float, duration:Float):Int
  {
    if (finished) return WAIT;
    if (!started)
    {
      idle += Math.max(0, elapsed);
      if (idle < DELAY) return WAIT;
      started = true;
      return START;
    }
    played += Math.max(0, elapsed);
    if (played < Math.max(1, duration)) return WAIT;
    finished = true;
    return STOP;
  }
}
