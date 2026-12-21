package backend;

/** Tracks the accept hold used to restart from the game-over screen. */
class DeathRestartInput
{
  /** Seconds of continuous accept input needed to skip the delay. */
  public static inline var HOLD_SECONDS:Float = 0.75;

  /** Duration of the current uninterrupted hold. */
  var heldSeconds:Float = 0;

  /** Create a fresh restart input tracker. */
  public function new() {}

  /**
   * Update the tracker and report whether restart was requested.
   * @param mode Selected restart mode.
   * @param pressed Accept was just pressed.
   * @param held Accept is currently held.
   * @param elapsed Seconds since the previous update.
   * @return Whether to start the restart.
   */
  public function update(mode:String, pressed:Bool, held:Bool, elapsed:Float):Bool
  {
    if (mode != 'Hold ACCEPT')
    {
      heldSeconds = 0;
      return mode != 'Off' && pressed;
    }
    if (!held)
    {
      heldSeconds = 0;
      return false;
    }
    if (!Math.isNaN(elapsed) && elapsed != Math.POSITIVE_INFINITY && elapsed != Math.NEGATIVE_INFINITY && elapsed > 0)
      heldSeconds += elapsed;
    return heldSeconds >= HOLD_SECONDS;
  }
}
