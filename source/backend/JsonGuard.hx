package backend;

import haxe.Json;

/** Safe JSON decoding helpers for user supplied documents. */
class JsonGuard
{
  /**
   * Parse a JSON document without propagating syntax errors into gameplay.
   * @param text Untrusted JSON text.
   * @return Parsed value, or null when parsing fails.
   */
  public static function parseOrNull(text:String):Dynamic
  {
    if (text == null || text.length == 0) return null;
    try return Json.parse(text) catch (_:Dynamic) return null;
  }
}
