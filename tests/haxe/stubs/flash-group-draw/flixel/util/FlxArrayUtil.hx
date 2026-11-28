package flixel.util;

class FlxArrayUtil
{
  public static function clearArray<T>(array:Array<T>):Array<T>
  {
    if (array != null)
      array.splice(0, array.length);
    return array;
  }
}
