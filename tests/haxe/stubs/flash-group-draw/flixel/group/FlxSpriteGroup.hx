package flixel.group;

import flixel.FlxBasic;
import flixel.group.FlxGroup.FlxTypedGroup;

class FlxTypedSpriteGroup<T:FlxBasic> extends FlxBasic
{
  public var group:FlxTypedGroup<T>;

  public function new(maxSize:Int = 0)
  {
    super();
    flixelType = SPRITEGROUP;
    group = new FlxTypedGroup<T>(maxSize);
  }
}
