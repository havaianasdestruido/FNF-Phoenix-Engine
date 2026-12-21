import backend.DeathRestartInput;

/** Verifies tap, hold, off and invalid-time behavior for game-over restart input. */
class DeathRestartInputSpec
{
  /** Run restart-input regression cases. */
  static function main():Void
  {
    final tap = new DeathRestartInput();
    check(tap.update('Tap', true, true, 0), 'tap restarts on just-pressed');
    check(!tap.update('Tap', false, true, 1), 'tap does not repeat while held');
    check(!tap.update('Off', true, true, 1), 'off ignores accept');
    check(tap.update('Tap', true, false, 0), 'tap works after off');

    final hold = new DeathRestartInput();
    check(!hold.update('Hold ACCEPT', false, true, 0.3), 'hold waits below threshold');
    check(!hold.update('Hold ACCEPT', false, true, 0.44), 'hold waits until threshold');
    check(hold.update('Hold ACCEPT', false, true, 0.01), 'hold triggers at threshold');
    check(hold.update('Hold ACCEPT', false, true, 0), 'held input remains active');

    final released = new DeathRestartInput();
    check(!released.update('Hold ACCEPT', false, true, 0.7), 'hold before release');
    check(!released.update('Hold ACCEPT', false, false, 0.2), 'release resets hold');
    check(!released.update('Hold ACCEPT', false, true, 0.7), 'fresh hold starts from zero');
    check(released.update('Hold ACCEPT', false, true, 0.05), 'fresh hold reaches threshold');

    final modeChange = new DeathRestartInput();
    check(!modeChange.update('Hold ACCEPT', false, true, 0.5), 'partial hold');
    check(!modeChange.update('Off', true, true, 1), 'mode change clears partial hold');
    check(!modeChange.update('Hold ACCEPT', false, true, 0.5), 'hold restarts after mode change');
    check(modeChange.update('Hold ACCEPT', false, true, 0.25), 'new hold reaches threshold');

    final invalidTime = new DeathRestartInput();
    check(!invalidTime.update('Hold ACCEPT', false, true, -2), 'negative time does not advance');
    check(!invalidTime.update('Hold ACCEPT', false, true, 0.7), 'valid hold still below threshold');
    check(invalidTime.update('Hold ACCEPT', false, true, 0.05), 'valid time reaches threshold');

    trace('DeathRestartInputSpec: PASS');
  }

  /**
   * Require a condition to hold.
   * @param condition Condition under test.
   * @param label Description of the case.
   * @throws On a failed assertion.
   */
  static function check(condition:Bool, label:String):Void
  {
    if (!condition) throw 'FAIL: $label';
  }
}
