package modchart;

using StringTools;

/**
 * Modifier percent storage: one value per modifier per player.
 *
 * Names are case-insensitive (NotITG/FunkinModchart parity: `Drunk`,
 * `drunk` and `DRUNK` are the same mod). Lane-specific variants are just
 * longer names (`drunk0`, `drunkX`, ...) — modifiers sum the base and the
 * lane-suffixed percents themselves via `Modifier.getPercent`.
 */
class PercentStore
{
	public static final PLAYER_COUNT:Int = 2;

	static inline final MAX_NORMALIZE_CACHE:Int = 512;
	static inline final MAX_CACHED_LANES:Int = 16;

	static var normalizeCache:Map<String, String> = new Map();
	static var normalizeCacheSize:Int = 0;
	static var laneKeyCache:Map<String, Array<String>> = new Map();
	static var laneKeyCacheSize:Int = 0;

	var percents:Map<String, Array<Float>> = new Map();
	var nonZeroCount:Int = 0;
	var suffixedNonZeroCount:Int = 0;

	/** Creates an empty modifier percent store. */
	public function new()
	{
	}

	/**
	 * Normalizes a modifier or percent identifier to trimmed lowercase.
	 *
	 * Already-normalized ASCII keys return with zero allocations; mixed-case
	 * identifiers are memoized in a bounded cache.
	 *
	 * @param name Raw modifier/percent name.
	 * @return Normalized lowercase key (`''` when `name` is `null` or blank).
	 */
	public static function normalize(name:String):String
	{
		if (name == null)
			return '';
		final len:Int = name.length;
		if (len == 0)
			return '';

		if (StringTools.fastCodeAt(name, 0) > 32 && StringTools.fastCodeAt(name, len - 1) > 32)
		{
			var alreadyNormalized:Bool = true;
			for (i in 0...len)
			{
				final c:Int = StringTools.fastCodeAt(name, i);
				if ((c >= 65 && c <= 90) || c > 127)
				{
					alreadyNormalized = false;
					break;
				}
			}
			if (alreadyNormalized)
				return name;
		}

		final cached:String = normalizeCache.get(name);
		if (cached != null)
			return cached;

		final normalized:String = name.toLowerCase().trim();
		if (normalizeCacheSize >= MAX_NORMALIZE_CACHE)
		{
			normalizeCache.clear();
			normalizeCacheSize = 0;
		}
		normalizeCache.set(name, normalized);
		normalizeCacheSize++;
		return normalized;
	}

	static inline function endsWithAsciiDigit(key:String):Bool
	{
		final len:Int = key.length;
		if (len == 0)
			return false;
		final last:Int = StringTools.fastCodeAt(key, len - 1);
		return last >= 48 && last <= 57;
	}

	static function resolveLaneKey(baseKey:String, lane:Int):String
	{
		var lanes:Array<String> = laneKeyCache.get(baseKey);
		if (lanes == null)
		{
			if (laneKeyCacheSize >= MAX_NORMALIZE_CACHE)
			{
				laneKeyCache.clear();
				laneKeyCacheSize = 0;
			}
			lanes = [];
			lanes.resize(MAX_CACHED_LANES);
			laneKeyCache.set(baseKey, lanes);
			laneKeyCacheSize++;
		}
		var key:String = lanes[lane];
		if (key == null)
		{
			key = baseKey + lane;
			lanes[lane] = key;
		}
		return key;
	}

	/**
	 * Sets `name` to `value` for one player (`0`/`1`) or all players (`player < 0`).
	 *
	 * @param name Modifier percent name (case-insensitive).
	 * @param value Target percent value.
	 * @param player Player side index, or `-1` for all sides.
	 */
	public function set(name:String, value:Float, player:Int = -1):Void
	{
		final key:String = normalize(name);
		if (key.length == 0)
			return;
		var values:Array<Float> = percents.get(key);
		if (values == null)
		{
			values = [0, 0];
			percents.set(key, values);
		}
		final digitKey:Bool = endsWithAsciiDigit(key);
		final nowNonZero:Bool = value != 0;
		if (player < 0)
		{
			for (i in 0...values.length)
			{
				final wasNonZero:Bool = values[i] != 0;
				if (wasNonZero != nowNonZero)
				{
					final delta:Int = nowNonZero ? 1 : -1;
					nonZeroCount += delta;
					if (digitKey)
						suffixedNonZeroCount += delta;
				}
				values[i] = value;
			}
		}
		else if (player < values.length)
		{
			final wasNonZero:Bool = values[player] != 0;
			if (wasNonZero != nowNonZero)
			{
				final delta:Int = nowNonZero ? 1 : -1;
				nonZeroCount += delta;
				if (digitKey)
					suffixedNonZeroCount += delta;
			}
			values[player] = value;
		}
	}

	/**
	 * Reads the stored percent for `name` on `player` (`0` when unset or out of range).
	 *
	 * @param name Modifier percent name (case-insensitive).
	 * @param player Player side index.
	 * @return Stored percent value, or `0`.
	 */
	public function get(name:String, player:Int):Float
	{
		if (nonZeroCount == 0 || player < 0 || player >= PLAYER_COUNT)
			return 0;
		final values:Array<Float> = percents.get(normalize(name));
		if (values == null)
			return 0;
		return values[player];
	}

	/**
	 * Returns `get(name, player) + get(name + lane, player)` without per-call string
	 * allocations when lane-suffixed percents are unset or cached.
	 *
	 * @param name Base modifier percent name.
	 * @param lane Receptor lane index.
	 * @param player Player side index.
	 * @return Sum of the base percent and the lane-specific percent.
	 */
	public function getLane(name:String, lane:Int, player:Int):Float
	{
		if (nonZeroCount == 0 || player < 0 || player >= PLAYER_COUNT)
			return 0;
		if (name == null)
			return get(null, player) + get(name + lane, player);

		final baseKey:String = normalize(name);
		var total:Float = 0;
		if (baseKey.length > 0)
		{
			final baseValues:Array<Float> = percents.get(baseKey);
			if (baseValues != null)
				total = baseValues[player];
		}

		if (suffixedNonZeroCount == 0)
			return total;

		final len:Int = name.length;
		if (lane >= 0 && lane < MAX_CACHED_LANES && len > 0 && StringTools.fastCodeAt(name, len - 1) > 32)
		{
			final laneValues:Array<Float> = percents.get(resolveLaneKey(baseKey, lane));
			if (laneValues != null)
				total += laneValues[player];
			return total;
		}

		return total + get(name + lane, player);
	}

	/**
	 * Returns whether `name` has ever been assigned in this store.
	 *
	 * @param name Modifier percent name (case-insensitive).
	 * @return `true` if `name` exists in the map.
	 */
	public function has(name:String):Bool
	{
		return percents.exists(normalize(name));
	}

	/** Clears all stored percents and resets active counters. */
	public function clear():Void
	{
		percents.clear();
		nonZeroCount = 0;
		suffixedNonZeroCount = 0;
	}

	/**
	 * True when every stored percent is zero (fast path for the adapter).
	 *
	 * @return `true` when no non-zero percent is stored.
	 */
	public inline function isIdle():Bool
	{
		return nonZeroCount == 0;
	}

	/**
	 * Lists all normalized percent keys present in the store.
	 *
	 * @return Array of normalized key names.
	 */
	public function names():Array<String>
	{
		final out:Array<String> = [];
		for (name in percents.keys())
			out.push(name);
		return out;
	}
}
