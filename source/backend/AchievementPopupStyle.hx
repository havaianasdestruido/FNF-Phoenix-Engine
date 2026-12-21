package backend;

/** Display rules for achievement notifications. */
class AchievementPopupStyle
{
  /** Return whether the selected mode displays notifications. */
  public static function visible(mode:String):Bool
  {
    return mode != 'Off';
  }

  /** Return the display scale for a notification mode. */
  public static function scale(mode:String):Float
  {
    return mode == 'Compact' ? 0.65 : 1;
  }
}
