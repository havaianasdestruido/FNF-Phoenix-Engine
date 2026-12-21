package play.helpers;

/** Determines whether a controller disconnection should interrupt gameplay. */
class ControllerPausePolicy
{
  /** Return whether a pending disconnect may open the pause menu. */
  public static function shouldPause(enabled:Bool, pending:Bool, started:Bool, canPause:Bool, paused:Bool, ending:Bool, automated:Bool):Bool
  {
    return enabled && pending && started && canPause && !paused && !ending && !automated;
  }
}
