import Toybox.Activity;
import Toybox.Lang;
import Toybox.Math;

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

    function initialize(cfg as Config) {
        _cfg = cfg;
        _p = _newArray(SAMPLE_WINDOW);
        tape = _newArray(TAPE_LENGTH);
        _npWin = new NpWindow();
        _lapNpWin = new NpWindow();
        wbal = (_cfg.wprime > 0.0) ? _cfg.wprime : 20000.0;
        _wprimePrev = wbal;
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

        // The lap distance is the difference from the odometer at the last lap.
        lapDistanceKm = distanceKm - _lapStartKm;
        if (lapDistanceKm < 0.0) { lapDistanceKm = 0.0; }

        // Timer paused (auto-pause, stop): no accumulation, no fake samples.
        if (dt <= 0.0) {
            return;
        }

        _p[_idx] = p;
        _idx = (_idx + 1) % SAMPLE_WINDOW;
        if (_filled < SAMPLE_WINDOW) { _filled++; }
        tape[tapeIdx] = p;
        tapeIdx = (tapeIdx + 1) % TAPE_LENGTH;

        power30 = average(30);
        powerSmooth = _smoothed(p);

        _updateTerrain(info, dt);
        _updateMmp();
        _updateProfile();
        _updateNp(p);
        _updateWbal(p, dt);
        _updateZones();
        _updateFuel();
        _updateLap(p);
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
        }
        var avgSpeedRaw = (info has :averageSpeed) ? info.averageSpeed : null;
        if (avgSpeedRaw != null) {
            speedAvg = (avgSpeedRaw as Number).toFloat() * 3.6;
        }
        var hrRaw = (info has :currentHeartRate) ? info.currentHeartRate : null;
        if (hrRaw != null) {
            hr = (hrRaw as Number).toNumber();
            hasHr = true;
        }
        var avgHrRaw = (info has :averageHeartRate) ? info.averageHeartRate : null;
        if (avgHrRaw != null) {
            hrAvg = (avgHrRaw as Number).toNumber();
        }
        var cadenceRaw = (info has :currentCadence) ? info.currentCadence : null;
        if (cadenceRaw != null) {
            cadence = (cadenceRaw as Number).toNumber();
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
        } else {
            _climbSeconds = 0;
            climbGain = 0.0;
            vam = 0.0;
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
}
