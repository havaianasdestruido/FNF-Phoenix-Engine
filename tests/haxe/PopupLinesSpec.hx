import play.objects.PopupLines;

/** Checks independent judgment and combo visibility. */
class PopupLinesSpec
{
  /** Runs the popup formatting cases. */
  static function main():Void
  {
    check(PopupLines.format('Sick', '001', true, true), 'Sick\n001');
    check(PopupLines.format('Sick', '001', true, false), 'Sick');
    check(PopupLines.format('Sick', '001', false, true), '001');
    check(PopupLines.format('Sick', '001', false, false), '');
    check(PopupLines.format('', '001', true, true), '001');
    check(PopupLines.format('Miss', '', true, true), 'Miss');
  }

  /** Verifies an exact result.
   * @param actual Produced text.
   * @param expected Required text.
   */
  static function check(actual:String, expected:String):Void
  {
    if (actual != expected) throw 'Expected "$expected", got "$actual"';
  }
}
