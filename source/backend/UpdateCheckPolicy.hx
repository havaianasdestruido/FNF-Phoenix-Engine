package backend;

/** Pure retry and timeout policy for the GitHub release checker. */
class UpdateCheckPolicy
{
  /** Maximum in flight time for a release request in seconds. */
  public static inline final TIMEOUT_SECONDS:Float = 15;

  /**
   * Decide whether a result can be reused during this process session.
   * @param succeeded Whether parsing and transport both completed successfully.
   * @return True for successful results, false for failures that should retry.
   */
  public static function shouldCache(succeeded:Bool):Bool
  {
    return succeeded;
  }

  /**
   * Check whether an in flight request exceeded its deadline.
   * @param elapsed Seconds elapsed since the request started.
   * @return True at or beyond the configured deadline.
   */
  public static function timedOut(elapsed:Float):Bool
  {
    return elapsed >= TIMEOUT_SECONDS;
  }
}
