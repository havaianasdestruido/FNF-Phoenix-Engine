package backend;

/** Defines the number of beats used by the song introduction. */
class CountdownStyle
{
  /** Use the standard five-beat sequence. */
  public static inline final NORMAL:String = 'Normal';
  /** Start at the final count and continue to GO and START. */
  public static inline final SHORT:String = 'Short';
  /** Start immediately. */
  public static inline final OFF:String = 'Off';

  /**
   * Return the first countdown callback index.
   * @param style Selected countdown style.
   * @return First index in the standard five-tick sequence.
   */
  public static function firstTick(style:String):Int
  {
    return switch (style)
    {
      case SHORT: 2;
      case OFF: 5;
      default: 0;
    }
  }
}
