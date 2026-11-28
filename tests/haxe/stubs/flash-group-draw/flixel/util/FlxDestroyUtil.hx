package flixel.util;

class FlxDestroyUtil
{
  public static function destroy<T>(object:Dynamic):Null<T>
  {
    if (object != null)
      object.destroy();
    return null;
  }
}
