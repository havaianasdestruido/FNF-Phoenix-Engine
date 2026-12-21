/** Regression tests for achievement notification display modes. */
class AchievementPopupStyleSpec
{
  /** Run the display mode assertions. */
  static function main():Void
  {
    if (!backend.AchievementPopupStyle.visible('Full')) throw 'Full must be visible';
    if (!backend.AchievementPopupStyle.visible('Compact')) throw 'Compact must be visible';
    if (backend.AchievementPopupStyle.visible('Off')) throw 'Off must be hidden';
    if (backend.AchievementPopupStyle.scale('Full') != 1) throw 'Full scale must be 1';
    if (backend.AchievementPopupStyle.scale('Compact') != 0.65) throw 'Compact scale must be 0.65';
    if (backend.AchievementPopupStyle.scale(null) != 1) throw 'Unknown modes must use full scale';
  }
}
