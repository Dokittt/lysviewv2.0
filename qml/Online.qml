// Lysview - what comes from the internet for the pages Weather and Fuel, and the place it is for. Nothing here is seen.
//
// A site is asked for with command 41, by its number; view/online.c has the unit let it through and tells so in `granted`. What leaves the car:
// a place rounded to a tenth of a degree (some 10 km) for the weather, and the name that is typed when a town is looked for. The fuel prices
// come as whole lists, and which stations are near is worked out here.
import QtQuick 2.0

Item {
    id: online
    property int granted: 0
    property string at: ""                        // the car's position, two whole numbers as the unit has them; "": not known
    property string kept: ""                      // from the last time: latitude and longitude of the town | fuel | how `at` is to be read, -1: not known yet | the town's name
    property bool awake: false                    // the dashboard or one of the pages is on the screen
    property string page: ""                      // which of them
    property bool pricesAsked: page === "fuel"
    property string via: "https://"
    signal command(int what, int value)

    // as in view/online.c, from 1
    property var sites: ["api.open-meteo.com", "geocoding-api.open-meteo.com", "storelocator.asda.com", "fuelprices.esso.co.uk", "www.sgnretail.uk", "fuel.motorfuelgroup.com", "api.sainsburys.co.uk", "www.bp.com", "jetlocal.co.uk"]
    property var lists: ({ 3: "/fuel_prices_data.json", 4: "/latestdata.json", 5: "/files/data/SGN_daily_fuel_prices.json", 6: "/fuel_prices_data.json", 7: "/v1/exports/latest/fuel_prices_data.json", 8: "/en_gb/united-kingdom/home/fuelprices/fuel_prices_data.json", 9: "/fuel_prices_data.json" })

    // ---- the place ----
    property var part: kept.split("|")
    property bool placed: part.length === 5
    property string fuel: placed ? part[2] : "E10"
    property int how: placed ? Number(part[3]) : -1
    property var raw: at === "" ? [0, 0] : at.split(" ").map(Number)
    property var car: how >= 0 && (raw[0] || raw[1]) ? read(how) : null
    property real lat: car ? car[0] : placed ? Number(part[0]) : 0
    property real lon: car ? car[1] : placed ? Number(part[1]) : 0
    property string where: car ? "Where the car is" : placed ? part[4] : ""

    // In which unit the car tells its position, and which number is first, is written nowhere. So each way to read it is tried, and the one that
    // puts the car into the town that was chosen is right.
    property var units: [10000000, 1000000, 3600000, 3686400, 921600, 360000, 100000, 460800]
    function read(way) { var u = units[way >> 1]; return way & 1 ? [raw[1] / u, raw[0] / u] : [raw[0] / u, raw[1] / u] }
    function learn() {
        if (!placed || how >= 0 || !raw[0] && !raw[1]) return
        var best = -1, least = 0.35                       // degrees, less than what two of the units differ by in Europe
        for (var i = 0; i < units.length * 2; i++) {
            var p = read(i), far = Math.max(Math.abs(p[0] - part[0]), Math.abs(p[1] - part[1]) * 0.6)
            if (far < least) { least = far; best = i }
        }
        if (best >= 0) { command(42, best); keep(part[0], part[1], fuel, best, part[4]) }
    }
    onRawChanged: learn()
    function keep(la, lo, f, way, name) {
        var s = [la, lo, f, way, String(name).replace(/\|/g, " ").slice(0, 60)].join("|")
        command(40, 0)
        for (var i = 0; i < s.length; i++) command(40, s.charCodeAt(i))
        command(40, -1)
        kept = s
    }
    function choose(town) { keep(town.latitude, town.longitude, fuel, -1, town.name); weather = null; failed = 0; learn(); soon.restart() }
    property var fuels: ["E10", "E5", "B7", "SDV"]
    property var fuelNames: ({ E10: "Petrol E10", E5: "Super petrol E5", B7: "Diesel B7", SDV: "Premium diesel" })
    function nextFuel() { keep(part[0], part[1], fuels[(fuels.indexOf(fuel) + 1) % 4], how, part[4]) }

    // ---- one question at a time ----
    property var jobs: []
    property var job: null
    function fetch(site, path, done) { jobs.push({ site: site, path: path, done: done, x: null }); next() }
    function next() {
        if (job || !jobs.length) return
        job = jobs.shift(); limit.restart(); command(41, job.site); go()
    }
    onGrantedChanged: go()
    function go() {
        if (!job || job.x || granted !== job.site) return
        var j = job, x = j.x = new XMLHttpRequest()
        x.onreadystatechange = function() { if (x.readyState === 4 && job === j) finish(x.status === 200 ? x.responseText : "") }
        x.open("GET", via + sites[j.site - 1] + j.path)
        x.send()
    }
    function finish(text) {
        var j = job, o = null
        job = null; limit.stop()
        try { if (text !== "") o = JSON.parse(text) } catch (e) {}
        j.done(o)
        if (jobs.length) next(); else if (!job) command(41, 0)
    }
    Timer { id: limit; interval: 25000; onTriggered: { var j = online.job; if (!j) return; online.finish(""); if (j.x) j.x.abort() } }

    // ---- the weather ----
    property var weather: null
    property double weatherOf: 0                  // when it came
    property var weatherAt: [0, 0]
    property double failed: 0
    property bool asking: false
    function look() {
        var now = Date.now()
        if (!awake || !placed) return
        if (pricesAsked && !loading && now - pricesOf > 3600000) prices()
        if (asking || now - failed < 60000) return
        if (weather && now - weatherOf < 1800000 && Math.abs(lat - weatherAt[0]) < 0.15 && Math.abs(lon - weatherAt[1]) < 0.25) return
        asking = true
        var here = [lat, lon]
        fetch(1, "/v1/forecast?latitude=" + lat.toFixed(1) + "&longitude=" + lon.toFixed(1) + "&current=temperature_2m,apparent_temperature,weather_code,is_day,wind_speed_10m"
              + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max"
              + "&forecast_days=4&wind_speed_unit=mph&timezone=auto", function(o) {
            asking = false
            if (o && o.current && o.hourly && o.daily) { weather = o; weatherOf = Date.now(); weatherAt = here; failed = 0 }
            else failed = Date.now()
        })
    }
    onAwakeChanged: soon.restart()
    onPageChanged: soon.restart()
    onLatChanged: soon.restart()
    onLonChanged: soon.restart()
    Timer { id: soon; interval: 50; onTriggered: online.look() }      // when all that changes together has
    Timer { interval: 20000; repeat: true; running: online.awake; onTriggered: online.look() }

    property string degrees: weather ? Math.round(weather.current.temperature_2m) + "°" : ""
    function kind(code, day) {                    // the World Meteorological Organization's numbers, as Open-Meteo has them: a picture and words
        if (code === 0) return day ? ["sun", "Clear"] : ["moon", "Clear"]
        if (code <= 2) return [day ? "partly" : "moon", code === 1 ? "Mostly clear" : "Partly cloudy"]
        if (code === 3) return ["cloud", "Cloudy"]
        if (code <= 48) return ["fog", "Fog"]
        if (code <= 57) return ["rain", "Drizzle"]
        if (code === 66 || code === 67) return ["rain", "Freezing rain"]
        if (code <= 67) return ["rain", code === 61 ? "Light rain" : code === 65 ? "Heavy rain" : "Rain"]
        if (code <= 77) return ["snow", "Snow"]
        if (code <= 82) return ["rain", "Showers"]
        if (code <= 86) return ["snow", "Snow showers"]
        return ["storm", "Thunderstorm"]
    }
    property var sky: weather ? kind(weather.current.weather_code, weather.current.is_day) : ["partly", ""]
    property var hours: {                         // the next seven: hour, picture, degrees, chance of rain
        var o = []
        if (!weather) return o
        var h = weather.hourly, first = weather.current.time.slice(0, 13)
        for (var i = 0; i < h.time.length && o.length < 7; i++) if (h.time[i].slice(0, 13) > first)
            o.push([h.time[i].slice(11, 13), kind(h.weather_code[i], h.is_day[i])[0], Math.round(h.temperature_2m[i]) + "°", (h.precipitation_probability[i] || 0) + "%"])
        return o
    }
    property var days: {
        var o = [], d = weather ? weather.daily : null
        for (var i = 1; d && i < d.time.length && i < 4; i++) {
            var t = d.time[i].split("-")
            o.push([i === 1 ? "Tomorrow" : Qt.formatDate(new Date(t[0], t[1] - 1, t[2]), "dddd"), kind(d.weather_code[i], 1), (d.precipitation_probability_max[i] || 0) + "% rain", Math.round(d.temperature_2m_max[i]) + "° / " + Math.round(d.temperature_2m_min[i]) + "°"])
        }
        return o
    }

    // ---- fuel prices: the lists that British retailers publish, all in one form ----
    property var stations: ({})                   // by their number: brand, address, latitude, longitude, prices, when
    property int heard: 0                         // counts up with every list
    property int loading: 0
    property double pricesOf: 0
    function prices() {
        pricesOf = Date.now()
        for (var s in lists) { loading++; fetch(Number(s), lists[s], take) }
    }
    function take(o) {
        loading--
        if (o && o.stations && o.stations.length) {
            var d = /^(\d+)\/(\d+)\/(\d+)/.exec(o.last_updated || ""), when = d ? new Date(d[3], d[2] - 1, d[1]).getTime() : 0
            if (Date.now() - when < 8 * 86400000) for (var i = 0; i < o.stations.length; i++) {      // some have not been kept up for months
                var s = o.stations[i], l = s.location || {}, was = stations[s.site_id]
                if (s.prices && (!was || was[5] <= when)) stations[s.site_id] = [s.brand, s.address, Number(l.latitude), Number(l.longitude), s.prices, when]
            }
        }
        if (!loading) { var any = false; for (var k in stations) { any = true; break } if (!any) pricesOf = Date.now() - 3540000 }      // none came: again in a minute
        heard++
    }
    property var near: {                          // the cheapest: name, address, pence, miles, days old
        var o = [], n = heard, across = 69.17 * Math.cos(lat * Math.PI / 180)
        for (var k in stations) {
            var s = stations[k], dy = (s[2] - lat) * 69.05, dx = (s[3] - lon) * across, far = Math.sqrt(dx * dx + dy * dy), p = Number(s[4][fuel])
            if (p < 10) p *= 100                          // some tell pounds
            if (far <= 15 && p >= 80 && p <= 350) o.push([s[0], s[1], p, far, Math.max(0, Math.floor((Date.now() - s[5]) / 86400000))])
        }
        return o.sort(function(a, b) { return a[2] - b[2] || a[3] - b[3] }).slice(0, 6)
    }
}
