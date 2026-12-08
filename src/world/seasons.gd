extends RefCounted
## Which season or holiday the village is dressed for, from the calendar
## (northern hemisphere: the game is set on the Italian coast).
##
##   Christmas  1 Dec - 6 Jan        Halloween  20 Oct - 2 Nov
##   Easter     the week before Easter Sunday, to Easter Monday
##   Winter     7 Jan - 19 Mar       Spring     20 Mar - 20 Jun
##   Summer     21 Jun - 22 Sep      Autumn     23 Sep - 30 Nov

const ALL := ["summer", "spring", "autumn", "winter", "christmas", "halloween", "easter"]
const NAMES := {"summer": "Summer", "spring": "Spring", "autumn": "Autumn", "winter": "Winter",
	"christmas": "Christmas", "halloween": "Halloween", "easter": "Easter"}


## Today's season, from the computer's clock.
static func today() -> String:
	var d := Time.get_date_dict_from_system()
	return for_date(int(d["year"]), int(d["month"]), int(d["day"]))


static func for_date(year: int, month: int, day: int) -> String:
	var doy := _day_of_year(year, month, day)
	var easter := easter_sunday(year)
	var e := _day_of_year(year, easter.x, easter.y)
	if doy >= e - 7 and doy <= e + 1:
		return "easter"
	if month == 12 or (month == 1 and day <= 6):
		return "christmas"
	if (month == 10 and day >= 20) or (month == 11 and day <= 2):
		return "halloween"
	var md := month * 100 + day
	if md < 320:
		return "winter"
	if md < 621:
		return "spring"
	if md < 923:
		return "summer"
	return "autumn"


## Easter Sunday (Gregorian), as Vector2i(month, day). Anonymous Gregorian algorithm.
@warning_ignore("integer_division")
static func easter_sunday(year: int) -> Vector2i:
	var a := year % 19
	var b := year / 100
	var c := year % 100
	var d := b / 4
	var e := b % 4
	var f := (b + 8) / 25
	var g := (b - f + 1) / 3
	var h := (19 * a + b - d - g + 15) % 30
	var i := c / 4
	var k := c % 4
	var l := (32 + 2 * e + 2 * i - h - k) % 7
	var m := (a + 11 * h + 22 * l) / 451
	var month := (h + l - 7 * m + 114) / 31
	var day := ((h + l - 7 * m + 114) % 31) + 1
	return Vector2i(month, day)


static func _day_of_year(year: int, month: int, day: int) -> int:
	var days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	if (year % 4 == 0 and year % 100 != 0) or year % 400 == 0:
		days[1] = 29
	var n := day
	for i in month - 1:
		n += int(days[i])
	return n
