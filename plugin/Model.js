.pragma library

var DEFAULT_IP = "192.168.1.64"

// Stream paths for the camera brands the panel knows. "custom" takes a
// whole address the user types.
var PRESETS = {
  hikvision:    { port: "554", path: "/Streaming/Channels/101" },
  hikvisionSub: { port: "554", path: "/Streaming/Channels/102" },
  dahua:        { port: "554", path: "/cam/realmonitor?channel=1&subtype=0" },
  custom:       { port: "554", path: "" }
}

function presetPath(preset) {
  return (PRESETS[preset] || PRESETS.hikvision).path
}

function validHost(host) {
  return /^[A-Za-z0-9.:\-\[\]]{1,253}$/.test(String(host || ""))
}

function validPort(port) {
  var n = Number(port)
  return /^[0-9]{1,5}$/.test(String(port)) && n > 0 && n < 65536
}

// The user name and password are percent-encoded, so a "#" or "@" in a
// password survives the trip into the URL (p#ss becomes p%23ss).
function buildUrl(c) {
  if (c.preset === "custom") return String(c.url || "").trim()
  var host = String(c.ip || "").trim()
  if (!validHost(host) || !validPort(c.port)) return ""
  var auth = ""
  if (String(c.user || "") !== "") {
    auth = encodeURIComponent(c.user)
    if (String(c.password || "") !== "") auth += ":" + encodeURIComponent(c.password)
    auth += "@"
  }
  var path = String(c.path || presetPath(c.preset))
  if (path !== "" && path.charAt(0) !== "/") path = "/" + path
  return "rtsp://" + auth + host + ":" + c.port + path
}

// The same address with the password hidden, for showing on screen.
function maskedUrl(url) {
  return String(url || "").replace(/^(rtsps?:\/\/[^:@\/]*:)[^@\/]*@/, "$1•••@")
}

function validUrl(url) {
  return /^rtsps?:\/\/[^\s]+$/.test(String(url || "")) && String(url).length < 1024
}

function parseStatus(text) {
  try {
    var s = JSON.parse(String(text || "").trim().split("\n").pop() || "{}")
    return {
      running: s.running === true,
      device: String(s.device || "").slice(0, 64),
      name: String(s.name || "").slice(0, 64),
      error: String(s.error || "").slice(0, 200)
    }
  } catch (e) {
    return { running: false, device: "", name: "", error: "" }
  }
}
