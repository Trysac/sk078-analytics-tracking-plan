# Reads grep output (file:line:text) and checks R01 and R02. The known events arrive in the variable known.
{
  if (!match($0, /^[^:]*:[0-9]+:/)) next
  where = substr($0, 1, RLENGTH - 1)
  text = substr($0, RLENGTH + 1)
  if (!match(text, /(^|[^A-Za-z0-9_])(track|capture)[ \t]*\([ \t]*["'][^"']*["']/)) next
  call = substr(text, RSTART, RLENGTH)
  sub(/^[^A-Za-z0-9_]/, "", call)
  sub(/^[^"']*["']/, "", call)
  sub(/["']$/, "", call)
  if (index(known, "," call ",") == 0) {
    print where ": SK078-R01 event " call " is not in the tracking plan"
    found = 1
  }
  if (call !~ /^[a-z][a-z0-9]*(_[a-z0-9]+)+$/) {
    print where ": SK078-R02 event " call " does not follow the object_action convention"
    found = 1
  }
}
END { exit found ? 1 : 0 }
