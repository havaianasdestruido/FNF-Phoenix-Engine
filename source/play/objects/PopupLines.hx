package play.objects;

/** Formats the independently visible lines of a judgment popup. */
class PopupLines
{
  /** Joins the enabled lines without leaving empty separators.
   * @param label Judgment label.
   * @param count Formatted combo count.
   * @param showRating Whether to include the label.
   * @param showCombo Whether to include the count.
   * @return Popup text.
   */
  public static function format(label:String, count:String, showRating:Bool, showCombo:Bool):String
  {
    final rating:String = showRating ? label : '';
    final combo:String = showCombo ? count : '';
    return rating.length > 0 && combo.length > 0 ? rating + '\n' + combo : rating + combo;
  }
}
