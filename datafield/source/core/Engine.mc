import Toybox.Activity;
import Toybox.Lang;
import Toybox.Math;
import Toybox.Position;
import Toybox.System;
import Toybox.Time;
import Toybox.Weather;

// 1 Hz engine. Everything expensive happens here, never in onUpdate().
// Model references: docs/03-science.md
//
// Units: Activity.Info gives elapsedTime and timerTime in MILLISECONDS, power in W,
// speed in m/s, distance in m. All internal values here are seconds / km / degrees.
//
// The athlete profile is derived from the ride itself (FTP, CP, W'), so nothing has to be
// entered by hand; a manual setting, when present, always wins. See _updateProfile().
class Engine {

    hidden var _cfg as Config;

    // rings
    hidden var _p as Array;
    hidden var _idx as Number = 0;
    hidden var _filled as Number = 0;

    // normalized power: one instance for the ride, one per lap, same formula
    hidden var _npWin as NpWindow;
    hidden var _lapNpWin as NpWindow;

    // W'bal recovery
    hidden var _subSum as Float = 0.0;
    hidden var _subCount as Number = 0;

    // terrain
    hidden var _lastAlt as Float = 0.0;
    hidden var _hasAlt as Boolean = false;
    hidden var _climbSeconds as Number = 0;

    // laps
    hidden var _lapPowerSum as Float = 0.0;
    hidden var _lapSamples as Number = 0;

    // time handling: timerTime is in ms
    hidden var _lastTimerMs as Number = -1;
    hidden var _tick as Number = 0;

    // ---- athlete profile (manual setting, else estimate, else default) ----
    var ftpEff as Float = 250.0;
    var cpEff as Float = 250.0;
    var wprimeEff as Float = 20000.0;
    var ftpAuto as Float = 0.0;
    var cpAuto as Float = 0.0;
    var wprimeAuto as Float = 0.0;
    hidden var _wprimePrev as Float = 0.0;

    // ---- published values (read by the pages) ----
    var power as Float = 0.0;
    var powerSmooth as Float = 0.0;
    var power30 as Float = 0.0;
    var hasPower as Boolean = false;

    // What the status bar reports next to the page name: a sensor that is not there
    // shows "--", and a timer that is not moving (auto-pause, stop) freezes the ride.
    var hasSpeed as Boolean = false;
    var hasCadence as Boolean = false;
    var paused as Boolean = false;

    // --- extra inputs (parity with EdgePro's 40+ values) -----------------------
    // Activity.Info exposes these; a missing field keeps the last value and the
    // status/valid flags say whether it may be shown (Values.valid).
    var calories as Number = 0;
    var maxPower as Number = 0;
    var maxHr as Number = 0;
    var maxSpeedKmh as Float = 0.0;
    var avgCadence as Number = 0;
    var movingTime as Number = 0;
    var altitude as Float = 0.0;
    var hasAltitude as Boolean = false;
    var descent as Float = 0.0;
    var power10 as Float = 0.0;
    var powerAvg as Float = 0.0;

    // gear: Di2 / AXS / eTap, read from Activity.Info (front/rear index and teeth)
    var gearFront as Number = 0;
    var gearRear as Number = 0;
    var gearFrontMax as Number = 0;
    var gearRearMax as Number = 0;
    var gearFrontTeeth as Number = 0;
    var gearRearTeeth as Number = 0;
    var hasGear as Boolean = false;

    // intensity and zones (max HR is a setting: no API exposes it to a data field)
    var pctFtp as Float = 0.0;
    var pctHrMax as Float = 0.0;
    var hrZone as Number = 0;
    var intensityFactor as Float = 0.0;
    var headingDeg as Number = 0;

    // body and fueling totals
    var choTotal as Float = 0.0;
    var fatTotal as Float = 0.0;
    var liquidMlH as Float = 0.0;
    var sodiumMgH as Float = 0.0;
    var eatInKj as Float = 0.0;
    var drinkInMin as Number = 0;
    var bottles as Number = 0;
    hidden var _lastEatKj as Float = 0.0;
    var eatFlash as Number = 0;

    // weather: Toybox.Weather, synced from the phone; null when there is none
    var hasWeather as Boolean = false;
    var wxTemp as Float = 0.0;
    var wxFeels as Float = 0.0;
    var wxWindKmh as Float = 0.0;
    var wxWindRel as Number = 0;
    var wxRain as Number = 0;
    var wxHumidity as Number = 0;
    var wxHourTemp as Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0];
    var wxHourRain as Array = [0, 0, 0, 0, 0, 0];
    var wxHours as Number = 0;

    // automatic theme: sunrise/sunset from the GPS position
    var daylight as Boolean = true;

    var np as Float = 0.0;
    var tss as Float = 0.0;
    var wbal as Float = 0.0;
    var wbalPct as Float = 100.0;
    var etaSec as Number = -1;
    var matches as Number = 0;

    var kj as Float = 0.0;
    var choGh as Float = 0.0;
    var fatGh as Float = 0.0;

    var speedKmh as Float = 0.0;
    var speedAvg as Float = 0.0;
    var hr as Number = 0;
    var hasHr as Boolean = false;
    var hrAvg as Number = 0;
    var cadence as Number = 0;

    var distanceKm as Float = 0.0;
    var elapsed as Number = 0;
    var ascent as Float = 0.0;
    var grade as Float = 0.0;
    var vam as Float = 0.0;
    var climbActive as Boolean = false;
    var climbGain as Float = 0.0;

    var zone as Number = 0;
    var zoneSeconds as Array<Number> = [0, 0, 0, 0, 0, 0, 0];

    // climb profile: a ring of altitude samples, one every 5 s of the current climb.
    // It is a drawing of the data the ride already has, not a new model: a point that
    // was never sampled is not invented (docs/03-science.md §10).
    var climbProfile as Array = [];
    var climbProfileIdx as Number = 0;
    var climbProfileN as Number = 0;
    var climbProfileMin as Float = 0.0;
    var climbProfileMax as Float = 0.0;

    // set when a workout step ends, consumed by the page (one beep per step)
    var wBeep as Boolean = false;

    // workout: a data field cannot read the device workout, so the interval is manual
    var wTarget as Float = 0.0;
    var wStepSec as Number = 300;
    var wStepLeft as Number = 0;
    var wStepCount as Number = 0;
    var wInTargetSec as Number = 0;
    var wInTarget as Boolean = false;
    var wFlash as Number = 0;

    var best5 as Float = 0.0;
    var best120 as Float = 0.0;
    var best300 as Float = 0.0;
    var best1200 as Float = 0.0;
    var durability as Float = 1.0;
    hidden var _earlyBest300 as Float = 0.0;
    hidden var _lateBest300 as Float = 0.0;

    var lapNumber as Number = 1;
    var lapTime as Number = 0;
    var lapPower as Float = 0.0;
    var lapNp as Float = 0.0;
    var lapDistanceKm as Float = 0.0;
    var prevLapTime as Number = 0;
    var prevLapPower as Float = 0.0;
    var prevLapNp as Float = 0.0;
    var prevLapDistanceKm as Float = 0.0;
    hidden var _lapStartKm as Float = 0.0;

    var tape as Array;
    var tapeIdx as Number = 0;

    // One ring per tile, filled once per second: each tile graphs its own value
    // instead of all four sharing the power tape (docs/06-ui-ux-audit.md, D2).
    hidden var _tileHist as Array = [];
    hidden var _tileIdx as Array = [];

    function initialize(cfg as Config) {
        _cfg = cfg;
        _p = _newArray(SAMPLE_WINDOW);
        tape = _newArray(TAPE_LENGTH);
        _npWin = new NpWindow();
        _lapNpWin = new NpWindow();
        wbal = (_cfg.wprime > 0.0) ? _cfg.wprime : 20000.0;
        _wprimePrev = wbal;

        _tileHist = [];
        _tileIdx = [];
        for (var i = 0; i < TILE_COUNT; i++) {
            _tileHist.add(new [TILE_SAMPLES]);
            _tileIdx.add(0);
        }

        climbProfile = _newArray(PROFILE_POINTS);
    }

    hidden function _newArray(size as Number) as Array {
        var a = new [size];
        for (var i = 0; i < size; i++) {
            a[i] = 0.0;
        }
        return a;
    }

    // ------------------------------------------------------------------
    // main entry, called once per second by the data field
    // ------------------------------------------------------------------
    function update(info as Activity.Info?) as Void {
        if (info == null) { return; }
        _tick++;

        var dt = 1.0;
        var timerRaw = (info has :timerTime) ? info.timerTime : null;
        if (timerRaw != null) {
            var ms = timerRaw as Number;
            if (_lastTimerMs >= 0) {
                dt = (ms - _lastTimerMs) / 1000.0;
                if (dt < 0.0) { dt = 0.0; }
                if (dt > 5.0) { dt = 5.0; }
            }
            _lastTimerMs = ms;
        }

        var elapsedRaw = (info has :elapsedTime) ? info.elapsedTime : null;
        if (elapsedRaw != null) {
            elapsed = ((elapsedRaw as Number) / 1000).toNumber();   // ms -> s
        }

        var p = 0.0;
        hasPower = false;
        var powerRaw = (info has :currentPower) ? info.currentPower : null;
        if (powerRaw != null) {
            p = (powerRaw as Number).toFloat();
            hasPower = true;
        }
        power = p;

        _updateSpeedAndHeart(info);
        _updateTotals(info, dt);
        _updateExtras(info);

        // The lap distance is the difference from the odometer at the last lap.
        lapDistanceKm = distanceKm - _lapStartKm;
        if (lapDistanceKm < 0.0) { lapDistanceKm = 0.0; }

        // Timer paused (auto-pause, stop): no accumulation, no fake samples.
        paused = (dt <= 0.0 && elapsed > 0);
        if (dt <= 0.0) {
            return;
        }

        _p[_idx] = p;
        _idx = (_idx + 1) % SAMPLE_WINDOW;
        if (_filled < SAMPLE_WINDOW) { _filled++; }
        tape[tapeIdx] = p;
        tapeIdx = (tapeIdx + 1) % TAPE_LENGTH;

        power30 = average(30);
        power10 = average(10);
        powerSmooth = _smoothed(p);

        _updateTerrain(info, dt);
        _updateMmp();
        _updateProfile();
        _updateNp(p);
        _updateWbal(p, dt);
        _updateZones();
        _updateFuel();
        _updateLap(p);
        _updateTileHist();
        _updateIntensity();
        _updateBody(dt);
        _updateWorkout(dt);
        _updateWeather();
        _updateDaylight(info);
    }

    hidden function _smoothed(p as Float) as Float {
        var n = _cfg.smoothing;
        if (n <= 1) { return p; }
        return average(n);
    }

    function average(n as Number) as Float {
        var count = n;
        if (_filled < count) { count = _filled; }
        if (count <= 0) { return 0.0; }
        var sum = 0.0;
        for (var k = 0; k < count; k++) {
            sum += _sampleAgo(k);
        }
        return sum / count;
    }

    hidden function _sampleAgo(offset as Number) as Float {
        var i = _idx - 1 - offset;
        while (i < 0) { i += SAMPLE_WINDOW; }
        var v = _p[i];
        if (v == null) { return 0.0; }
        return v as Float;
    }

    // Activity.Info fields are nullable: read each one into a local, check it, then cast.
    hidden function _updateSpeedAndHeart(info as Activity.Info) as Void {
        var speedRaw = (info has :currentSpeed) ? info.currentSpeed : null;
        if (speedRaw != null) {
            speedKmh = (speedRaw as Number).toFloat() * 3.6;
            hasSpeed = true;
        } else if (elapsed > 5) {
            hasSpeed = false;
        }
        var avgSpeedRaw = (info has :averageSpeed) ? info.averageSpeed : null;
        if (avgSpeedRaw != null) {
            speedAvg = (avgSpeedRaw as Number).toFloat() * 3.6;
        }
        var hrRaw = (info has :currentHeartRate) ? info.currentHeartRate : null;
        if (hrRaw != null) {
            hr = (hrRaw as Number).toNumber();
            hasHr = true;
        } else if (elapsed > 5) {
            hasHr = false;
        }
        var avgHrRaw = (info has :averageHeartRate) ? info.averageHeartRate : null;
        if (avgHrRaw != null) {
            hrAvg = (avgHrRaw as Number).toNumber();
        }
        var cadenceRaw = (info has :currentCadence) ? info.currentCadence : null;
        if (cadenceRaw != null) {
            cadence = (cadenceRaw as Number).toNumber();
            hasCadence = true;
        } else if (elapsed > 5) {
            hasCadence = false;
        }
    }

    hidden function _updateTotals(info as Activity.Info, dt as Float) as Void {
        var distanceRaw = (info has :elapsedDistance) ? info.elapsedDistance : null;
        if (distanceRaw != null) {
            distanceKm = (distanceRaw as Number).toFloat() / 1000.0;
        }
        // The device already integrates ascent correctly; do not double count it.
        var ascentRaw = (info has :totalAscent) ? info.totalAscent : null;
        if (ascentRaw != null) {
            ascent = (ascentRaw as Number).toFloat();
        }
        if (hasPower && dt > 0.0) {
            kj += power * dt / 1000.0;
        }
        // Moving time: only the seconds the bike is actually moving (city, stops).
        if (hasSpeed && speedKmh > 1.0 && dt > 0.0) {
            movingTime++;
        }
    }

    hidden function _updateNp(p as Float) as Void {
        _npWin.push(p);
        np = _npWin.np();

        if (ftpEff > 0.0) {
            var intensity = np / ftpEff;
            tss = (elapsed.toFloat() * np * intensity) / (ftpEff * 3600.0) * 100.0;
        }
    }

    // Skiba & Clarke (2021) / Pugh et al. (2022) differential model.
    hidden function _updateWbal(p as Float, dt as Float) as Void {
        var cp = cpEff;
        var wprime = wprimeEff;

        if (p > cp) {
            wbal -= (p - cp) * dt;
        } else {
            _subSum += p;
            _subCount++;
            var meanSub = _subSum / _subCount;
            var dcp = cp - meanSub;
            if (dcp < 0.0) { dcp = 0.0; }
            var tau = 546.0 * Math.pow(2.718281828, -0.01 * dcp).toFloat() + 316.0;
            wbal = wprime - (wprime - wbal) * Math.pow(2.718281828, -dt / tau).toFloat();
        }

        if (wbal < 0.0) { wbal = 0.0; }
        if (wbal > wprime) { wbal = wprime; }
        wbalPct = (wbal / wprime) * 100.0;

        if (p > cp && wbal > 0.0) {
            var eta = (wbal / (p - cp)).toNumber();
            etaSec = (eta > 86400) ? 86400 : eta;
        } else {
            etaSec = -1;
        }

        matches = (cp > 0.0) ? (wbal / (cp * 0.2 * 60.0)).toNumber() : 0;
    }

    // One sample per second, so one second per sample is exact here.
    hidden function _updateZones() as Void {
        zone = _cfg.zoneOf(powerSmooth, cpEff);
        if (zone < 0) { zone = 0; }
        if (zone > 6) { zone = 6; }
        if (hasPower) {
            zoneSeconds[zone] = zoneSeconds[zone] + 1;
        }
    }

    hidden function _updateMmp() as Void {
        if (_filled >= 5) {
            var m5 = average(5);
            if (m5 > best5) { best5 = m5; }
        }
        if (_tick % 15 == 0) {
            if (_filled >= 120) {
                var m120 = average(120);
                if (m120 > best120) { best120 = m120; }
            }
            if (_filled >= 300) {
                var m300 = average(300);
                if (m300 > best300) { best300 = m300; }
                if (kj < 1000.0 && m300 > _earlyBest300) { _earlyBest300 = m300; }
                if (kj > DURABILITY_KJ && m300 > _lateBest300) { _lateBest300 = m300; }
            }
            if (_filled >= 1200) {
                var m1200 = average(1200);
                if (m1200 > best1200) { best1200 = m1200; }
            }
        }
        if (_earlyBest300 > 0.0 && _lateBest300 > 0.0) {
            durability = _lateBest300 / _earlyBest300;
        }
    }

    // ------------------------------------------------------------------
    // athlete profile, derived from the ride: nothing to enter by hand
    //
    // A Connect IQ data field cannot read the FTP stored in the Garmin profile: the
    // platform exposes no such API, and it cannot read FIT history either. What it can do
    // is estimate the numbers from the power it sees, and keep updating them as the best
    // efforts improve. Weight and VO2max are not derivable from power on the device.
    // ------------------------------------------------------------------
    hidden function _updateProfile() as Void {
        // FTP: 95% of the best 20 min (Coggan), available after 20 min of riding.
        if (best1200 > 0.0) {
            ftpAuto = 0.95 * best1200;
        }

        // CP and W' from the best 2, 5 and 20 min, with the same least-squares fit as
        // coach/aicoach/model.py:critical_power_2p. These are exactly the points the coach
        // fits in build_profile (PROFILE_DURATIONS): change one side, change the other.
        // Accepted only when the result is physiologically plausible and the fit is tight,
        // never from noise.
        if (best120 > 0.0 && best300 > 0.0 && best1200 > 0.0) {
            var fit = _fitCp(best120, best300, best1200);
            var cp = fit[0] as Float;
            var wp = fit[1] as Float;
            var r2 = fit[2] as Float;
            if (cp >= 50.0 && cp <= 600.0 && wp >= 3000.0 && wp <= 40000.0 && r2 >= 0.9) {
                cpAuto = cp;
                wprimeAuto = wp;
            }
        }

        // Precedence: manual setting, then the estimate, then a safe default.
        ftpEff = (_cfg.ftp > 0.0) ? _cfg.ftp : ((ftpAuto > 0.0) ? ftpAuto : 250.0);
        var cpPick = (_cfg.cp > 0.0) ? _cfg.cp : cpAuto;
        cpEff = (cpPick > 0.0) ? cpPick : ftpEff;
        var wPick = (_cfg.wprime > 0.0) ? _cfg.wprime : wprimeAuto;
        wprimeEff = (wPick > 0.0) ? wPick : 20000.0;

        // When the estimate moves W', keep the balance at the same percentage instead of
        // letting a bigger reservoir look like a device fault.
        if (_wprimePrev > 0.0 && wprimeEff != _wprimePrev) {
            wbal = wbal * wprimeEff / _wprimePrev;
        }
        _wprimePrev = wprimeEff;
        if (wbal > wprimeEff) { wbal = wprimeEff; }
    }

    // Where a profile number comes from, shown next to CP and W' in Analysis: "man" for a
    // value entered in the settings, "auto" for the on-board estimate, "def" for the
    // fallback used before the fit is possible. Same precedence as _updateProfile().
    function cpSource() as String {
        return _profileSource(_cfg.cp, cpAuto);
    }

    function wprimeSource() as String {
        return _profileSource(_cfg.wprime, wprimeAuto);
    }

    hidden function _profileSource(manualValue as Float, autoValue as Float) as String {
        if (manualValue > 0.0) { return "man"; }
        if (autoValue > 0.0) { return "auto"; }
        return "def";
    }

    // Least squares of P = CP + W'/t on three best-effort points. Returns [CP, W', r2];
    // [0, 0, 0] when the points cannot give a line.
    hidden function _fitCp(p2 as Float, p5 as Float, p20 as Float) as Array {
        var xs = [1.0 / 120.0, 1.0 / 300.0, 1.0 / 1200.0];
        var ys = [p2, p5, p20];

        var n = 3;
        var mx = 0.0;
        var my = 0.0;
        for (var i = 0; i < n; i++) {
            mx += (xs[i] as Float);
            my += (ys[i] as Float);
        }
        mx = mx / n;
        my = my / n;

        var sxx = 0.0;
        var sxy = 0.0;
        for (var i = 0; i < n; i++) {
            var dx = (xs[i] as Float) - mx;
            var dy = (ys[i] as Float) - my;
            sxx += dx * dx;
            sxy += dx * dy;
        }
        if (sxx <= 0.0) { return [0.0, 0.0, 0.0]; }

        var slope = sxy / sxx;
        var intercept = my - slope * mx;

        var ssTot = 0.0;
        var ssRes = 0.0;
        for (var i = 0; i < n; i++) {
            var dy = (ys[i] as Float) - my;
            var resid = (ys[i] as Float) - (intercept + slope * (xs[i] as Float));
            ssTot += dy * dy;
            ssRes += resid * resid;
        }
        var r2 = (ssTot > 0.0) ? (1.0 - ssRes / ssTot) : 1.0;

        return [intercept, slope, r2];
    }

    // Frayn equations: substrate oxidation estimated from power.
    // Same constants as coach/aicoach/model.py (docs/03-science.md).
    hidden function _updateFuel() as Void {
        if (!hasPower) {
            choGh = 0.0;
            fatGh = 0.0;
            return;
        }
        var cp = cpEff;
        var vo2 = power30 * 0.0137;              // L/min, ~21% gross efficiency
        var rer = 0.82 + 0.10 * (power30 / cp);
        if (rer < 0.82) { rer = 0.82; }
        if (rer > 0.99) { rer = 0.99; }
        var vco2 = rer * vo2;

        var choMin = 4.55 * vco2 - 3.21 * vo2;
        var fatMin = 1.67 * (vo2 - vco2);
        if (choMin < 0.0) { choMin = 0.0; }
        if (fatMin < 0.0) { fatMin = 0.0; }
        choGh = choMin * 60.0;
        fatGh = fatMin * 60.0;
    }

    hidden function _updateTerrain(info as Activity.Info, dt as Float) as Void {
        var deltaAlt = 0.0;
        var altitudeRaw = (info has :altitude) ? info.altitude : null;
        if (altitudeRaw != null) {
            var altitude = (altitudeRaw as Number).toFloat();
            if (_hasAlt) {
                deltaAlt = altitude - _lastAlt;
                if (climbActive && deltaAlt > 0.0 && deltaAlt < 5.0) {
                    climbGain += deltaAlt;
                }
            }
            _lastAlt = altitude;
            _hasAlt = true;
        }

        var speedMs = speedKmh / 3.6;
        if (speedMs > 0.5 && dt > 0.0) {
            var g = (deltaAlt / (speedMs * dt)) * 100.0;
            if (g > -30.0 && g < 30.0) {
                grade = grade * 0.9 + g * 0.1;
            }
        }

        climbActive = grade > 3.0;
        if (climbActive) {
            _climbSeconds++;
            vam = (climbGain / _climbSeconds) * 3600.0;
            // one altitude sample every 5 s, so the card can draw the profile
            if (_climbSeconds % 5 == 1 && hasAltitude) {
                climbProfile[climbProfileIdx] = altitude;
                climbProfileIdx = (climbProfileIdx + 1) % PROFILE_POINTS;
                if (climbProfileN < PROFILE_POINTS) { climbProfileN++; }
                if (climbProfileN == 1) {
                    climbProfileMin = altitude;
                    climbProfileMax = altitude;
                }
                if (altitude < climbProfileMin) { climbProfileMin = altitude; }
                if (altitude > climbProfileMax) { climbProfileMax = altitude; }
            }
        } else {
            _climbSeconds = 0;
            climbGain = 0.0;
            vam = 0.0;
            climbProfileN = 0;
            climbProfileIdx = 0;
        }
    }

    // Per-lap metrics: same NP window class as the ride, restarted at every lap.
    hidden function _updateLap(p as Float) as Void {
        lapTime++;

        _lapNpWin.push(p);
        lapNp = _lapNpWin.np();

        if (hasPower) {
            _lapPowerSum += p;
            _lapSamples++;
            lapPower = _lapPowerSum / _lapSamples;
        }
    }

    // Called from the data field onTimerLap(): a lap was written to the FIT file.
    function onLap() as Void {
        prevLapTime = lapTime;
        prevLapPower = lapPower;
        prevLapNp = lapNp;
        prevLapDistanceKm = lapDistanceKm;
        lapTime = 0;
        lapPower = 0.0;
        lapNp = 0.0;
        lapDistanceKm = 0.0;
        _lapStartKm = distanceKm;
        _lapPowerSum = 0.0;
        _lapSamples = 0;
        _lapNpWin.reset();
        lapNumber++;
    }

    // ------------------------------------------------------------------
    // per-tile mini graphs
    //
    // One ring per tile, filled once per second. The four tiles on Ride used to draw
    // the same power tape whatever they held (RidePage.mc v1, docs/06-ui-ux-audit.md D2).
    // A value that cannot be shown yet is stored as null, never as zero: a missing
    // sensor must not look like a flat graph.
    // ------------------------------------------------------------------
    hidden function _updateTileHist() as Void {
        var tiles = _cfg.tiles;
        for (var i = 0; i < TILE_COUNT; i++) {
            var key = (i < tiles.size()) ? (tiles[i] as String) : "";
            var hist = _tileHist[i] as Array;
            var idx = _tileIdx[i] as Number;
            if (key.length() > 0 && Values.valid(key, self)) {
                hist[idx] = Values.number(key, self);
            } else {
                hist[idx] = null;
            }
            _tileIdx[i] = (idx + 1) % TILE_SAMPLES;
        }
    }

    // The ring of a tile and the index of its oldest sample, so a page can walk it
    // without knowing how the history is stored.
    function tileHist(i as Number) as Array {
        if (i < 0 || i >= TILE_COUNT) { return _tileHist[0] as Array; }
        return _tileHist[i] as Array;
    }

    function tileHistIdx(i as Number) as Number {
        if (i < 0 || i >= TILE_COUNT) { return _tileIdx[0] as Number; }
        return _tileIdx[i] as Number;
    }

    // ------------------------------------------------------------------
    // extra inputs, intensity, body, weather, daylight, workout
    // ------------------------------------------------------------------

    hidden function _asFloat(v as Object, def as Float) as Float {
        if (v == null) { return def; }
        if (v instanceof Lang.Float) { return v as Lang.Float; }
        if (v instanceof Lang.Number) { return (v as Lang.Number).toFloat(); }
        return def;
    }

    // Activity.Info exposes calories, max power/HR/speed, cadence, altitude,
    // descent, heading and the bicycle derailleurs. One read per second, no math.
    hidden function _updateExtras(info as Activity.Info) as Void {
        var c = (info has :calories) ? info.calories : null;
        if (c != null) { calories = (c as Number).toNumber(); }
        var mp = (info has :maxPower) ? info.maxPower : null;
        if (mp != null) { maxPower = (mp as Number).toNumber(); }
        var mh = (info has :maxHeartRate) ? info.maxHeartRate : null;
        if (mh != null) { maxHr = (mh as Number).toNumber(); }
        var ms = (info has :maxSpeed) ? info.maxSpeed : null;
        if (ms != null) { maxSpeedKmh = (ms as Number).toFloat() * 3.6; }
        var ac = (info has :averageCadence) ? info.averageCadence : null;
        if (ac != null) { avgCadence = (ac as Number).toNumber(); }
        var ap = (info has :averagePower) ? info.averagePower : null;
        if (ap != null) { powerAvg = (ap as Number).toFloat(); }
        var alt = (info has :altitude) ? info.altitude : null;
        if (alt != null) {
            altitude = (alt as Number).toFloat();
            hasAltitude = true;
        }
        var de = (info has :totalDescent) ? info.totalDescent : null;
        if (de != null) { descent = (de as Number).toFloat(); }
        var hd = (info has :currentHeading) ? info.currentHeading : null;
        if (hd != null) { headingDeg = ((hd as Number).toFloat() * 57.2958).toNumber(); }

        var gf = (info has :frontDerailleurIndex) ? info.frontDerailleurIndex : null;
        var gr = (info has :rearDerailleurIndex) ? info.rearDerailleurIndex : null;
        if (gf != null && gr != null) {
            gearFront = (gf as Number).toNumber();
            gearRear = (gr as Number).toNumber();
            hasGear = true;
            var gfm = (info has :frontDerailleurMax) ? info.frontDerailleurMax : null;
            if (gfm != null) { gearFrontMax = (gfm as Number).toNumber(); }
            var grm = (info has :rearDerailleurMax) ? info.rearDerailleurMax : null;
            if (grm != null) { gearRearMax = (grm as Number).toNumber(); }
            var gfs = (info has :frontDerailleurSize) ? info.frontDerailleurSize : null;
            if (gfs != null) { gearFrontTeeth = (gfs as Number).toNumber(); }
            var grs = (info has :rearDerailleurSize) ? info.rearDerailleurSize : null;
            if (grs != null) { gearRearTeeth = (grs as Number).toNumber(); }
        } else if (elapsed > 5) {
            hasGear = false;
        }
    }

    // % of CP and % of max HR, plus the HR zone. The HR ceiling is a setting,
    // because the platform gives a data field no API for the max heart rate.
    hidden function _updateIntensity() as Void {
        pctFtp = (ftpEff > 0.0 && hasPower) ? (power30 / ftpEff) * 100.0 : 0.0;
        var ceiling = (_cfg.hrMax > 0) ? _cfg.hrMax : 190;
        pctHrMax = hasHr ? (hr.toFloat() / ceiling.toFloat()) * 100.0 : 0.0;
        if (pctHrMax < 60.0) { hrZone = 0; }
        else if (pctHrMax < 70.0) { hrZone = 1; }
        else if (pctHrMax < 80.0) { hrZone = 2; }
        else if (pctHrMax < 90.0) { hrZone = 3; }
        else { hrZone = 4; }
        intensityFactor = (ftpEff > 0.0) ? np / ftpEff : 0.0;
    }

    // Fueling totals and the eat/drink plan. The plan is arithmetic from the
    // settings (carb target, bottle size, reminder), not a new scientific model:
    // the oxidation itself stays in _updateFuel (Frayn, docs/03-science.md §4).
    hidden function _updateBody(dt as Float) as Void {
        if (hasPower && dt > 0.0) {
            choTotal += (choGh / 3600.0) * dt;
            fatTotal += (fatGh / 3600.0) * dt;
        }

        var bottle = _cfg.bottleMl;
        if (bottle < 100) { bottle = 750; }
        liquidMlH = _cfg.carbTargetGh.toFloat() * 0.6;
        sodiumMgH = liquidMlH * 0.5;                       // ~500 mg per litre
        bottles = (elapsed > 0) ? ((elapsed.toFloat() / 3600.0) * (liquidMlH / bottle.toFloat())).toNumber() : 0;
        drinkInMin = (liquidMlH > 0.0) ? ((bottle.toFloat() / liquidMlH) * 60.0).toNumber() : 0;

        var perKj = _cfg.eatReminderKj.toFloat();
        if (perKj > 0.0) {
            eatInKj = perKj - (kj - _lastEatKj);
            if (eatInKj < 0.0) {
                eatInKj = perKj;
                _lastEatKj = kj;
                eatFlash = 10;
            }
        } else {
            eatInKj = 0.0;
        }
        if (eatFlash > 0) { eatFlash--; }
    }

    // Weather from the phone (Toybox.Weather): current conditions and the next
    // three hours. Null on a device without it (Edge 1030 has it) or without a
    // synced forecast: the page then says "--", it does not invent wind or rain.
    hidden function _updateWeather() as Void {
        if (_tick % 60 != 1) { return; }
        var cc = Weather.getCurrentConditions();
        if (cc == null) {
            hasWeather = false;
            return;
        }
        hasWeather = true;
        var t = cc.temperature;
        if (t != null) { wxTemp = _asFloat(t, wxTemp); }
        var f = cc.feelsLikeTemperature;
        if (f != null) { wxFeels = _asFloat(f, wxFeels); }
        var ws = cc.windSpeed;
        if (ws != null) {
            var kmh = _asFloat(ws, -1.0);
            if (kmh >= 0.0) { wxWindKmh = kmh * 3.6; }
        }
        var wb = cc.windBearing;
        if (wb != null) {
            var rel = _asFloat(wb, 0.0).toNumber() - headingDeg;
            while (rel < 0) { rel += 360; }
            while (rel >= 360) { rel -= 360; }
            wxWindRel = rel;
        }
        var rain = cc.precipitationChance;
        if (rain != null) { wxRain = (rain as Number).toNumber(); }
        var hum = cc.relativeHumidity;
        if (hum != null) { wxHumidity = (hum as Number).toNumber(); }

        var hf = Weather.getHourlyForecast();
        if (hf != null) {
            wxHours = 6;
            for (var i = 0; i < 6 && i < hf.size(); i++) {
                var h = hf[i] as Weather.HourlyForecast;
                var ht = h.temperature;
                if (ht != null) { wxHourTemp[i] = _asFloat(ht, 0.0); }
                var hp = h.precipitationChance;
                if (hp != null) { wxHourRain[i] = (hp as Number).toNumber(); }
            }
        }
    }

    // Day or night, once a minute, from the GPS position and the sun times. With
    // no fix the clock decides (07:00-20:00), so the theme still changes.
    hidden function _updateDaylight(info as Activity.Info) as Void {
        // first seconds, then once a minute: the sun does not move faster than that
        if (_tick > 2 && _tick % 60 != 0) { return; }

        var loc = (info has :currentLocation) ? info.currentLocation : null;
        if (loc == null) {
            var c = System.getClockTime();
            daylight = (c.hour >= 7 && c.hour < 20);
            return;
        }
        var now = Time.now();
        var sunRise = Weather.getSunrise(loc as Position.Location, now);
        var sunSet = Weather.getSunset(loc as Position.Location, now);
        if (sunRise == null || sunSet == null) { return; }
        var t = now.value();
        daylight = (t >= sunRise.value() && t < sunSet.value());
    }

    // Workout: a manual target, because a Connect IQ data field cannot read the
    // structured workout the device is running (docs/01-product-spec.md §2.7).
    // Target ±5% for stepSec, then the next step starts and flashes.
    hidden function _updateWorkout(dt as Float) as Void {
        if (wTarget != _cfg.wTarget) {
            wTarget = _cfg.wTarget;
            wStepSec = _cfg.wStepSec;
            wStepLeft = wStepSec;
            wStepCount = 0;
            wInTargetSec = 0;
        }
        if (wTarget <= 0.0 || wStepSec <= 0) {
            wInTarget = false;
            return;
        }
        wStepLeft--;
        if (wStepLeft < 0) {
            wStepLeft = wStepSec;
            wStepCount++;
            wFlash = 8;
            wBeep = true;
        }
        wInTarget = hasPower && powerSmooth >= wTarget * 0.95 && powerSmooth <= wTarget * 1.05;
        if (wInTarget) { wInTargetSec++; }
        if (wFlash > 0) { wFlash--; }
    }
}
