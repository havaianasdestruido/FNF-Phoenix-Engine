package backend;

import shaders.RGBPalette.RGBShaderReference;

import Main;
import data.Song.SwagSong;
import objects.Character;
import objects.Note;
import play.PlayState;
import haxe.io.Bytes;
import haxe.io.Path;
#if !flash
import lime.app.Application;
#end

import data.Section;

class CoolUtil
{
	public static var defaultDifficulties:Array<String> = ['Easy', 'Normal', 'Hard'];

	public static var defaultDifficultiesFull:Array<String> = ['Easy', 'Normal', 'Hard', 'Erect', 'Nightmare'];
	public static var defaultDifficulty:String = 'Normal'; // The chart that has no suffix and starting difficulty on Freeplay/Story Mode

	public static var defaultDifficultyThings:Array<String> = ['Normal', 'normal'];

	public static var difficulties:Array<String> = [];

	public static var currentDifficulty:String = 'Normal';

	public static var defaultSongs:Array<String> = [
		'tutorial',
		'bopeebo',
		'fresh',
		'dad battle',
		'spookeez',
		'south',
		'monster',
		'pico',
		'philly nice',
		'blammed',
		'satin panties',
		'high',
		'milf',
		'cocoa',
		'eggnog',
		'winter horrorland',
		'senpai',
		'roses',
		'thorns',
		'ugh',
		'guns',
		'stress',
		'darnell',
		'lit up',
		'2hot'
	];
	public static var defaultSongsFormatted:Array<String> = ['dad-battle', 'philly-nice', 'satin-panties', 'winter-horrorland', 'lit-up'];

	public static var defaultCharacters:Array<String> = [
		'dad',
		'gf',
		'gf-car',
		'gf-christmas',
		'gf-pixel',
		'gf-tankmen',
		'mom',
		'mom-car',
		'monster',
		'monster-christmas',
		'parents-christmas',
		'pico',
		'pico-player',
		'senpai',
		'senpai-angry',
		'spirit',
		'spooky',
		'tankman',
		'tankman-player'
	];

	inline public static function quantize(f:Float, snap:Float)
	{
		// changed so this actually works lol
		var m:Float = Math.fround(f * snap);
		// trace(snap); yo why does it trace the snap
		return (m / snap);
	}

	/**
	 * Wrap an index into `[0, length)` using modulo arithmetic. Callers can add or subtract
	 * a scroll delta before passing it here to wrap past either end of a list.
	 */
	public static function clampIndex(index:Int, length:Int):Int
	{
		if (length <= 0) return 0;
		var i = index % length;
		if (i < 0) i += length;
		return i;
	}

	/** Compatibility wrapper; Phoenix release ordering lives in PhoenixVersion. */
	public static function isVersionNewer(versionA:String, versionB:String):Bool {
		return PhoenixVersion.isNewer(versionA, versionB);
	}

	// Resolution scaling is used with native resizable windows, not AIR's window model.
	#if (desktop && !air)
	public static var resW:Float = 1;
	public static var resH:Float = 1;
	public static var baseW:Float = 1;
	public static var baseH:Float = 1;

	inline public static function resetResScale(wid:Int = 1280, height:Int = 720)
	{
		resW = wid / baseW;
		resH = height / baseH;
	}
	#end

	public static var getUsername = CoolSystemStuff.getUsername;
	public static var getUserPath = CoolSystemStuff.getUserPath;
	public static var getTempPath = CoolSystemStuff.getTempPath;

	public static function selfDestruct():Void // this function instantly deletes your JS Engine build. i stole this from vs marcello source so if this gets used for malicious purposes im removing it
	{
		#if sys
		if (Main.superDangerMode)
		{
			// make a batch file that will delete the game, run the batch file, then close the game
			var crazyBatch:String = "@echo off\ntimeout /t 3\n@RD /S /Q \"" + Sys.getCwd() + "\"\nexit";
			File.saveContent(getTempPath() + "/die.bat", crazyBatch);
			new Process(getTempPath() + "/die.bat", []);
		}
		Sys.exit(0);
		#end
	}

	public static function checkForOBS():Bool
	{
		#if sys
		// Reading the process list needs a repaintable window, so drop out of
		// fullscreen for the duration and then restore the exact mode the
		// player had (exclusive fullscreen, borderless, ...) through WindowMode.
		final mode:String = WindowMode.current();
		WindowMode.apply(WindowMode.WINDOWED);
		var tasklist:String = "";
		var frrrt:Bytes = new Process("tasklist", []).stdout.readAll();
		tasklist = frrrt.getString(0, frrrt.length);
		WindowMode.apply(mode);
		return tasklist.contains("obs64.exe") || tasklist.contains("obs32.exe");
		#else
		return false;
		#end
	}

	/**
	 * Can be used to check if your using a specific version of an OS (or if your using a certain OS).
	 */
	public static function hasVersion(vers:String):Bool
	{
		#if !flash
		return lime.system.System.platformLabel.toLowerCase().indexOf(vers.toLowerCase()) != -1;
		#else
		return false;
		#end
	}

	public static function getSongDuration(musicTime:Float, musicLength:Float, precision:Int = 0):String
	{
		final secondsMax:Int = Math.floor((musicLength - musicTime) / 1000); // 1 second = 1000 miliseconds
		var secs:String = '' + Math.floor(secondsMax) % 60;
		var mins:String = "" + Math.floor(secondsMax / 60) % 60;
		final hour:String = '' + Math.floor(secondsMax / 3600) % 24;

		if (secs.length < 2)
			secs = '0' + secs;

		var formattedTime:String = mins + ":" + secs;
		if (hour != "0")
		{
			if (mins.length < 2)
				mins = "0" + mins;
			formattedTime = hour + ":" + mins + ":" + secs;
		}
		if (precision > 0)
		{
			var secondsForMS:Float = ((musicLength - musicTime) / 1000) % 60;
			var seconds:Int = Std.int((secondsForMS - Std.int(secondsForMS)) * Math.pow(10, precision));
			formattedTime += ".";
			formattedTime += seconds;
		}
		return formattedTime;
	}

	public static function formatTime(musicTime:Float, precision:Int = 0):String
	{
		var secs:String = '' + Math.floor(musicTime / 1000) % 60;
		var mins:String = "" + Math.floor(musicTime / 1000 / 60) % 60;
		var hour:String = '' + Math.floor((musicTime / 1000 / 3600)) % 24;
		var days:String = '' + Math.floor((musicTime / 1000 / 86400)) % 7;
		var weeks:String = '' + Math.floor((musicTime / 1000 / (86400 * 7)));

		if (secs.length < 2 && Math.floor((musicTime / 1000 / 86400)) == 0)
			secs = '0' + secs;

		var formattedTime:String = mins + ":" + secs;
		if (Math.floor((musicTime / 1000 / 3600)) != 0 && Math.floor((musicTime / 1000 / 86400)) == 0)
		{
			if (mins.length < 2)
				mins = "0" + mins;
			formattedTime = hour + ":" + mins + ":" + secs;
		}
		if (Math.floor((musicTime / 1000 / 86400)) != 0 && Math.floor((musicTime / 1000 / (86400 * 7))) == 0)
		{
			formattedTime = days + 'd ' + hour + 'h ' + mins + "m " + secs + 's';
		}
		if (Math.floor((musicTime / 1000 / (86400 * 7))) != 0)
		{
			formattedTime = weeks + 'w ' + days + 'd ' + hour + 'h ' + mins + "m " + secs + 's';
		}
		if (precision > 0)
		{
			var secondsForMS:Float = (musicTime / 1000) % 60;
			var seconds:Int = Std.int((secondsForMS - Std.int(secondsForMS)) * Math.pow(10, precision));
			formattedTime += ".";
			if (precision > 1 && Std.string(seconds).length < precision)
			{
				var zerosToAdd:Int = precision - Std.string(seconds).length;
				for (i in 0...zerosToAdd)
					formattedTime += '0';
			}
			formattedTime += seconds;
		}
		return formattedTime;
	}
	
	private static final SUFFIXES1:Array<String> = ['', 'mi', 'bi', 'tri', 'quadri', 'quinti', 'sexti', 'septi', 'octi', 'noni'];
	private static final TEN_SUFFIXES:Array<Array<String>> = [['', '', ''], ['deci', 'n', ''], ['viginti', 'm', 's'], ['trigenti', 'n', 's'], ['quadraginti', 'n', 's'], ['quinquaginti', 'n', 's'], ['sexaginti', 'n', ''], ['septuaginti', 'n', ''],['octoginti', 'm', 'x'], ['nonaginti', '', '']];
	private static final DEC_SUFFIXES:Array<Array<Dynamic>> = [['', false], ['un', false], ['duo', false], ['tre', true], ['quattuor', false], ['quin', false], ['se', true], ['septe', true], ['octo', false], ['nove', true]];
	private static final CENTI_SUFFIXES:Array<Array<String>> = [['', '', ''], ['centi', 'n', 'x'], ['ducenti', 'n', ''], ['trecenti', 'n', 's'], ['quadringenti', 'n', 's'], ['quingenti', 'n', 's'], ['sescenti', 'n', ''], ['septingenti', 'n', ''], ['octingenti', 'm', 'x'], ['nongenti', '', '']];
	
	/**
	 * Formats a number in compact notation (e.g. `1.5 thousand`, `2 million`).
	 * Numbers below 1000 have no illion suffix and are returned as a plain
	 * value with at most two decimals (`999` -> `999`); values at or below
	 * 0.001 (including `0`) return `"0"`. Sub-1000 inputs used to index the
	 * suffix tables at `-1` and crash with a null access.
	 */
	public static function formatCompactNumber(number:Float):String
	{
		var magnitude:Int = -1;
		var num:Float = number;

		while (num >= 1000.0)
		{
			num /= 1000.0;
			magnitude++;
		}

		// Sub-1000 (and negative) values have magnitude -1: there is no suffix
		// to build, so return the plain floored value instead of indexing the
		// suffix tables out of bounds.
		if (magnitude == -1)
		{
			var subUnit:Float = Math.floor(num * 100) / 100;
			return Math.abs(subUnit) <= 0.001 ? "0" : "" + subUnit;
		}

		// Determine which suffixes to use
		var unitIndex:Int = Math.floor(magnitude % 10);
		var tenIndex:Int = Math.floor((magnitude / 10) % 10);
		var centiIndex:Int = Math.floor(magnitude / 100);

		var unitSubSuffix1:String = tenIndex == 0 && centiIndex > 0 ? CENTI_SUFFIXES[centiIndex][1] : TEN_SUFFIXES[tenIndex][1];
		var unitSubSuffix2:String = tenIndex == 0 && centiIndex > 0 ? CENTI_SUFFIXES[centiIndex][2] : TEN_SUFFIXES[tenIndex][2];
		var unitSubSuffix3:String = unitIndex != 3 && unitIndex != 6 ? unitSubSuffix1 : unitIndex == 3 && unitSubSuffix2 == 'x' ? 's' : unitSubSuffix2;

		var unitSuffix:String = magnitude <= 10 ? SUFFIXES1[unitIndex] : DEC_SUFFIXES[unitIndex][0];
		if (magnitude > 10 && DEC_SUFFIXES[unitIndex][1]) unitSuffix += unitSubSuffix3;
		var tenSuffix:String = TEN_SUFFIXES[tenIndex][0];
		var centiSuffix:String = CENTI_SUFFIXES[centiIndex][0];

		var finalSuffix:String = unitSuffix + tenSuffix + centiSuffix;
		var compactValue:Float = Math.floor(num * 100) / 100; // Use the floor value for the compact representation

		if (compactValue <= 0.001) {
			return "0"; // Return 0 if compactValue = null
		} else {
			var illionRepresentation:String = "";

			if (magnitude > -1) {
				illionRepresentation += finalSuffix;
			}

				if (magnitude > 0) illionRepresentation += "llion";

			return compactValue + (magnitude == -1 ? "" : " ") + (magnitude == 0 ? 'thousand' : illionRepresentation);
		}
	}

	public static function zeroFill(value:Int, digits:Int)
	{
		var length:Int = Std.string(value).length;
		var format:String = "";
		if (length < digits)
		{
			for (i in 0...(digits - length))
				format += "0";
			format += Std.string(value);
		}
		else
			format = Std.string(value);
		return format;
	}

	public static function getHealthColors(char:Character):Array<Int>
	{
		if (char != null)
			return char.healthColorArray;
		else
			return [255, 0, 0];
	}

	public static final beats:Array<Int> = [
		4, 8, 12, 16, 24, 32, 48, 64, 96, 128, 192, 256, 384, 512, 768, 1024, 1536, 2048, 3072, 6144
	];

	static var foundQuant:Int = 0;
	static var theCurBPM:Float = 0;
	static var stepCrochet:Float = 0;
	static var latestBpmChangeIndex = 0;
	static var latestBpmChange = null;

	public static function checkNoteQuant(note:Note, timeToCheck:Float, ?rgbShader:RGBShaderReference)
	{
		if (ClientPrefs.noteColorStyle == 'Quant-Based' && (ClientPrefs.showNotes && ClientPrefs.enableColorShader))
		{
			theCurBPM = Conductor.bpm;
			stepCrochet = (60 / theCurBPM) * 1000;
			latestBpmChangeIndex = -1;
			latestBpmChange = null;

			// bpmChangeMap is sorted ascending by songTime; binary search for
			// the rightmost entry with songTime <= timeToCheck (O(log n)).
			var __map = Conductor.bpmChangeMap;
			var __n = __map.length;
			var __lo = 0;
			var __hi = __n - 1;
			var __idx = -1;
			while (__lo <= __hi)
			{
				var __mid = (__lo + __hi) >> 1;
				if (timeToCheck >= __map[__mid].songTime)
				{
					__idx = __mid;
					__lo = __mid + 1;
				}
				else
				{
					__hi = __mid - 1;
				}
			}
			if (__idx >= 0)
			{
				latestBpmChangeIndex = __idx;
				latestBpmChange = __map[__idx];
			}
			if (latestBpmChangeIndex >= 0)
			{
				theCurBPM = latestBpmChange.bpm;
				timeToCheck -= latestBpmChange.songTime;
				stepCrochet = (60 / theCurBPM) * 1000;
			}

			var beat = Math.round((timeToCheck / stepCrochet) * 1536); // really stupid but allows the game to register every single quant
			for (i in 0...beats.length)
			{
				if (beat % (6144 / beats[i]) == 0)
				{
					beat = beats[i];
					foundQuant = i;
					break;
				}
			}

			if (rgbShader != null)
			{
				final quantColors:Array<FlxColor> = objects.NoteColors.quantRGB(foundQuant);
				rgbShader.r = quantColors[0];
				rgbShader.g = quantColors[1];
				rgbShader.b = quantColors[2];
			}
		}
	}

	public static function getDifficultyFilePath(num:Null<Int> = null)
	{
		if (num == null)
			num = PlayState.storyDifficulty;

		var fileSuffix:String = difficulties[num].toLowerCase();
		if (fileSuffix != defaultDifficulty.toLowerCase())
		{
			fileSuffix = '-' + fileSuffix;
		}
		else
		{
			fileSuffix = '';
		}
		return Paths.formatToSongPath(fileSuffix);
	}

	public static function difficultyString():String
	{
		return difficulties[PlayState.storyDifficulty].toUpperCase();
	}

	public static function getMinAndMax(value1:Float, value2:Float):Array<Float>
	{
		var minAndMaxs = new Array<Float>();

		var min = Math.min(value1, value2);
		var max = Math.max(value1, value2);

		minAndMaxs.push(min);
		minAndMaxs.push(max);

		return minAndMaxs;
	}

	inline public static function boundTo(value:Float, min:Float, max:Float):Float
	{
		return clamp(value, min, max);
	}

	inline public static function clamp(value:Float, min:Float, max:Float):Float
	{
		return Math.max(min, Math.min(max, value));
	}

	/**
	 * Read a newline-delimited text file, returning an empty list when absent.
	 * Mod-root paths are checked before the filesystem is queried.
	 * @param path Filesystem path or embedded asset path.
	 * @return Trimmed, non-empty lines from the file.
	 */
	inline public static function coolTextFile(path:String):Array<String>
	{
		#if (sys && MODS_ALLOWED)
		if (path != null && path.startsWith('mods/') && path.length > 5 && !ModPathPolicy.isSafeRelative(path.substr(5))) return [];
		#end
		var daList:String = null;
		#if (sys && MODS_ALLOWED)
		if (FileSystem.exists(path))
			daList = File.getContent(path);
		#else
		var assetPath:String = path;
		if (assetPath != null && !Assets.exists(assetPath) && assetPath.indexOf(':') == -1 && assetPath.startsWith('assets/'))
		{
			var rest:String = assetPath.substr('assets/'.length);
			var slashIdx:Int = rest.indexOf('/');
			if (slashIdx > 0)
			{
				var libCandidate:String = rest.substr(0, slashIdx) + ':' + assetPath;
				if (Assets.exists(libCandidate))
					assetPath = libCandidate;
			}
		}
		if (assetPath != null && Assets.exists(assetPath))
			daList = Assets.getText(assetPath);
		#end
		return daList != null ? listFromString(daList) : [];
	}

	inline public static function colorFromString(color:String):FlxColor
	{
		var hideChars:EReg = ~/[\t\n\r]/;
		var color:String = hideChars.split(color).join('').trim();
		if (color.startsWith('0x'))
			color = color.substring(color.length - 6);

		var colorNum:Null<FlxColor> = FlxColor.fromString(color);
		if (colorNum == null)
			colorNum = FlxColor.fromString('#$color');
		return colorNum != null ? colorNum : FlxColor.WHITE;
	}

	inline public static function listFromString(string:String):Array<String>
	{
		final daList:Array<String> = string.trim().split('\n');
		return [for (i in 0...daList.length) daList[i].trim()];
	}

	public static function floorDecimal(value:Float, decimals:Int):Float
	{
		if (decimals < 1)
			return Math.floor(value);

		var tempMult:Float = Math.pow(10, decimals);
		var newValue:Float = Math.floor(value * tempMult);
		return newValue / tempMult;
	}

	public static function dominantColor(sprite:flixel.FlxSprite):Int
	{
		var countByColor:Map<Int, Int> = [];
		sprite.useFramePixels = true;
		for (col in 0...sprite.frameWidth)
		{
			for (row in 0...sprite.frameHeight)
			{
				var colorOfThisPixel:Int = sprite.framePixels.getPixel32(col, row);
				if (colorOfThisPixel != 0)
				{
					if (countByColor.exists(colorOfThisPixel))
					{
						countByColor[colorOfThisPixel] = countByColor[colorOfThisPixel] + 1;
					}
					else if (countByColor[colorOfThisPixel] != 13520687 - (2 * 13520687))
					{
						countByColor[colorOfThisPixel] = 1;
					}
				}
			}
		}
		var maxCount = 0;
		var maxKey:Int = 0; // after the loop this will store the max color
		countByColor[flixel.util.FlxColor.BLACK] = 0;
		for (key in countByColor.keys())
		{
			if (countByColor[key] >= maxCount)
			{
				maxCount = countByColor[key];
				maxKey = key;
			}
		}
		sprite.useFramePixels = false;
		return maxKey;
	}

	/**
		Funny handler for `Application.current.window.alert` that *doesn't* crash on Linux or other platforms.

		@param message Message of the error.
		@param title Title of the error.

		@author Leather128
	**/
	public static function coolError(message:Null<String> = null, title:Null<String> = null):Void
	{
		#if (!linux && !flash)
		lime.app.Application.current.window.alert(message, title);
		#else
		trace(title + " - " + message, ERROR);

		var text:FlxText = new FlxText(8, 0, 1280, title + " - " + message, 24);
		text.color = FlxColor.RED;
		text.borderSize = 1.5;
		text.borderColor = FlxColor.BLACK;
		text.scrollFactor.set();
		text.cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];

		FlxG.state.add(text);

		FlxTween.tween(text, {alpha: 0, y: 8}, 5, {
			onComplete: function(_)
			{
				FlxG.state.remove(text);
				text.destroy();
			}
		});
		#end
	}

	public static function numberArray(max:Int, ?min = 0):Array<Int>
	{
		return [for (i in min...max) i];
	}

	public static function browserLoad(site:String)
	{
		#if linux
		Sys.command('/usr/bin/xdg-open', [site]);
		#else
		FlxG.openURL(site);
		#end
	}

	public static function getNoteAmount(song:SwagSong, ?bothSides:Bool = true, ?oppNotes:Bool = false):Int
	{
		var total:Int = 0;
		for (section in song.notes)
		{
			if (bothSides)
				total += section.sectionNotes.length;
			else
			{
				for (songNotes in section.sectionNotes)
				{
					if (!oppNotes && (songNotes[1] < 4 ? section.mustHitSection : !section.mustHitSection))
						total += 1;
					if (oppNotes && (songNotes[1] < 4 ? !section.mustHitSection : section.mustHitSection))
						total += 1;
				}
			}
		}
		return total;
	}

	/** Quick Function to Fix Save Files for Flixel 5
		if you are making a mod, you are gonna wanna change "ShadowMario" to something else
		so Base Psych saves won't conflict with yours
		@BeastlyGabi
	**/
	@:access(flixel.util.FlxSave.validate)
	inline public static function getSavePath():String
	{
		final company:String = FlxG.stage.application.meta.get('company');
		return '$company/${flixel.util.FlxSave.validate(FlxG.stage.application.meta.get('file'))}';
	}

	public static function setTextBorderFromString(text:FlxText, border:String)
	{
		switch (border.toLowerCase().trim())
		{
			case 'shadow':
				text.borderStyle = SHADOW;
			case 'outline':
				text.borderStyle = OUTLINE;
			case 'outline_fast', 'outlinefast':
				text.borderStyle = OUTLINE_FAST;
			default:
				text.borderStyle = NONE;
		}
	}

	/** Show a native message box; Windows uses the owned Unicode dialog backend. */
	public static function sendMsgBox(message:String, title:String = "Phoenix Engine"):Bool
	{
		#if (cpp && windows)
		return Windows.alert(message, title);
		#else
		showPopUp(message, title);
		return false;
		#end
	}

	public static function showPopUp(message:String, title:String):Void
	{
		#if ((!ios || !iphonesim) && !flash)
		try
		{
			lime.app.Application.current.window.alert(message, title);
		}
		catch (e:Dynamic)
			trace('$title - $message');
		#else
		trace('$title - $message');
		#end
	}
}
