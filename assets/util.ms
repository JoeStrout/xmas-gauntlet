// util.ms: small helpers missing from MiniScript 2's built-ins.
// Importing this module installs them as globals.

min = function(a, b)
	if a < b then return a else return b
end function

max = function(a, b)
	if a > b then return a else return b
end function

// Look up key in map m, returning defaultValue if it's not there.
mapGet = function(m, key, defaultValue=null)
	if m.hasIndex(key) then return m[key]
	return defaultValue
end function

globals.min = @min
globals.max = @max
globals.mapGet = @mapGet
