// util.ms: small helpers missing from MiniScript 2's built-ins.
// Importing this module installs them as globals, and also imports the
// standard mapUtil (for map.get(key, default) and friends).

import "mapUtil"

min = function(a, b)
	if a < b then return a else return b
end function

max = function(a, b)
	if a > b then return a else return b
end function

globals.min = @min
globals.max = @max
