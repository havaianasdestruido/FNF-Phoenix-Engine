package flixel.util;

import flixel.FlxBasic;

class FlxSort
{
  public static inline var ASCENDING:Int = -1;
  public static inline var DESCENDING:Int = 1;

  public static inline function byValues(order:Int, value1:Float, value2:Float):Int
  {
    return (value1 < value2) ? order : ((value1 > value2) ? -order : 0);
  }

  public static inline function byZIndex(order:Int, a:FlxBasic, b:FlxBasic):Int
  {
    if (a == null || b == null)
      return 0;
    return byValues(order, a.renderOrder, b.renderOrder);
  }
}
