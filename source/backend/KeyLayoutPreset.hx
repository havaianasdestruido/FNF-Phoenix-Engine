package backend;

/** Applies a four-lane keyboard preset while leaving other controls unchanged. */
class KeyLayoutPreset
{
  /** Names of the lanes in left-to-right order. */
  public static final LANES:Array<String> = ['note_left', 'note_down', 'note_up', 'note_right'];

  /**
   * Replace the lane bindings with the supplied primary and alternate keys.
   * @param bindings Existing control bindings.
   * @param primary Four primary keys in lane order.
   * @param alternate Four alternate keys in lane order.
   * @return Whether the preset was applied.
   */
  public static function apply<T>(bindings:Map<String, Array<T>>, primary:Array<T>, alternate:Array<T>):Bool
  {
    if (bindings == null || primary == null || alternate == null || primary.length != LANES.length || alternate.length != LANES.length)
      return false;

    for (index in 0...LANES.length)
      bindings.set(LANES[index], [primary[index], alternate[index]]);
    return true;
  }
}
