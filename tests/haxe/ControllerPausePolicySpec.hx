/** Regression tests for controller disconnect pausing. */
class ControllerPausePolicySpec
{
  /** Run all pause eligibility cases. */
  static function main():Void
  {
    final policy = play.helpers.ControllerPausePolicy.shouldPause;
    if (!policy(true, true, true, true, false, false, false)) throw 'Active disconnect must pause';
    if (policy(false, true, true, true, false, false, false)) throw 'Disabled must not pause';
    if (policy(true, false, true, true, false, false, false)) throw 'No disconnect must not pause';
    if (policy(true, true, false, true, false, false, false)) throw 'Pre-countdown must not pause';
    if (policy(true, true, true, false, false, false, false)) throw 'Pause lock must be respected';
    if (policy(true, true, true, true, true, false, false)) throw 'Already paused must not pause';
    if (policy(true, true, true, true, false, true, false)) throw 'Ending must not pause';
    if (policy(true, true, true, true, false, false, true)) throw 'Automated play must not pause';
  }
}
