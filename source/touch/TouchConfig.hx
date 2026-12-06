package touch;

import flixel.FlxG;

/**
 * Persistent settings for the on-screen controls.
 * Everything is stored in FlxG.save.data (fields prefixed with "tc_") and has a
 * safe default, so it can be read before the save file has been bound.
 */
class TouchConfig
{
	public static inline var STYLE_HITBOX:Int = 0; // 4 full-height lanes (like the Psych Engine mobile "hitbox")
	public static inline var STYLE_BUTTONS:Int = 1; // 4 separate arrow buttons

	public static var style(get, set):Int;
	public static var opacity(get, set):Float; // 0.10 - 1.00
	public static var hitboxHeight(get, set):Float; // 0.30 - 1.00 (fraction of the screen height)
	public static var buttonScale(get, set):Float; // 0.60 - 1.40
	public static var haptics(get, set):Bool;
	public static var menuPad(get, set):Bool; // show D-pad + A/B in menus
	public static var swapPad(get, set):Bool; // D-pad on the right, A/B on the left

	static function read(key:String, def:Dynamic):Dynamic
	{
		var s = FlxG.save;
		if (s == null || s.data == null)
			return def;
		var v:Dynamic = Reflect.field(s.data, key);
		return v == null ? def : v;
	}

	static function write(key:String, value:Dynamic):Void
	{
		var s = FlxG.save;
		if (s == null || s.data == null)
			return;
		Reflect.setField(s.data, key, value);
		s.flush();
	}

	static inline function clamp(v:Float, lo:Float, hi:Float):Float
		return v < lo ? lo : (v > hi ? hi : v);

	static function get_style():Int
		return Std.int(read("tc_style", STYLE_HITBOX));

	static function set_style(v:Int):Int
	{
		write("tc_style", v);
		return v;
	}

	static function get_opacity():Float
		return clamp(read("tc_opacity", 0.55), 0.1, 1.0);

	static function set_opacity(v:Float):Float
	{
		v = Math.round(clamp(v, 0.1, 1.0) * 100) / 100;
		write("tc_opacity", v);
		return v;
	}

	static function get_hitboxHeight():Float
		return clamp(read("tc_hbheight", 0.60), 0.3, 1.0);

	static function set_hitboxHeight(v:Float):Float
	{
		v = Math.round(clamp(v, 0.3, 1.0) * 100) / 100;
		write("tc_hbheight", v);
		return v;
	}

	static function get_buttonScale():Float
		return clamp(read("tc_btnscale", 1.0), 0.6, 1.4);

	static function set_buttonScale(v:Float):Float
	{
		v = Math.round(clamp(v, 0.6, 1.4) * 100) / 100;
		write("tc_btnscale", v);
		return v;
	}

	static function get_haptics():Bool
		return read("tc_haptics", true) == true;

	static function set_haptics(v:Bool):Bool
	{
		write("tc_haptics", v);
		return v;
	}

	static function get_menuPad():Bool
		return read("tc_menupad", true) == true;

	static function set_menuPad(v:Bool):Bool
	{
		write("tc_menupad", v);
		return v;
	}

	static function get_swapPad():Bool
		return read("tc_swappad", false) == true;

	static function set_swapPad(v:Bool):Bool
	{
		write("tc_swappad", v);
		return v;
	}

	public static function reset():Void
	{
		style = STYLE_HITBOX;
		opacity = 0.55;
		hitboxHeight = 0.60;
		buttonScale = 1.0;
		haptics = true;
		menuPad = true;
		swapPad = false;
	}

	/** Changes whenever any setting changes; used to know when the layout must be rebuilt. */
	public static function signature():String
		return style + "|" + opacity + "|" + hitboxHeight + "|" + buttonScale + "|" + menuPad + "|" + swapPad;
}
