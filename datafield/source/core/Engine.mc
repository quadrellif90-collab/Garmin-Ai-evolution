using Toybox.Activity;
using Toybox.Lang;
using Toybox.Math;

// 1 Hz engine. Everything expensive happens here, never in onUpdate().
// Model references: docs/03-science.md
//
// Units: Activity.Info gives elapsedTime and timerTime in MILLISECONDS, power in W,
// speed in m/s, distance in m. All internal values here are seconds / km / degrees.
class Engine {

    hidden var _cfg as Config;

    // rings
    hidden var _p as Array;
    hidden var _idx as Number = 0;
    hidden var _filled as Number = 0;
    hidden var _tape as Array;
    hidden var _tapeIdx as Number = 0;

    // NP
    hidden var _npRing as Array;
    hidden var _npIdx as Number = 0;
    hidden var _npAccum as Float = 0.0;
    hidden var _npCount as Number = 0;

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
    var altitude as Float = 0.0;
    var climbActive as Boolean = false;
    var climbGain as Float = 0.0;

    var zone as Number = 0;
    var zoneSeconds as Array = [0, 0, 0, 0, 0, 0, 0];

    var best5 as Float = 0.0;
    var best60 as Float = 0.0;
    var best300 as Float = 0.0;
    var best1200 as Float = 0.0;
    var earlyBest300 as Float = 0.0;
    var lateBest300 as Float = 0.0;
    var durability as Float = 1.0;

    var lapNumber as Number = 1;
    var lapTime as Number = 0;
    var lapPower as Float = 0.0;
    var prevLapTime as Number = 0;
    var prevLapPower as Float = 0.0;

    var tape as Array;
    var tapeIdx as Number = 0;

    function initialize(cfg as Config) {
        _cfg = cfg;
        _p = _newArray(SAMPLE_WINDOW);
        _tape = _newArray(TAPE_LENGTH);
        _npRing = _newArray(NP_WINDOW_SAMPLES);
        tape = _tape;
        wbal = _cfg.wprime;
    }

    hidden function _newArray(size as Number) as Array {
        var a = new [size];
        for (var i = 0; i < size; i++) {
            a[i] = 0.0;
        }
        return a;
    }

    function reset() as Void {
        for (var i = 0; i < SAMPLE_WINDOW; i++) { _p[i] = 0.0; }
        for (var j = 0; j < TAPE_LENGTH; j++) { _tape[j] = 0.0; }
        _idx = 0;
        _filled = 0;
        _tapeIdx = 0;
        tapeIdx = 0;
        _npAccum = 0.0;
        _npCount = 0;
        _subSum = 0.0;
        _subCount = 0;
        _lapPowerSum = 0.0;
        _lapSamples = 0;
        _lastTimerMs = -1;
        _tick = 0;
        kj = 0.0;
        wbal = _cfg.wprime;
        wbalPct = 100.0;
        ascent = 0.0;
        climbGain = 0.0;
        best5 = 0.0;
        best60 = 0.0;
        best300 = 0.0;
        best1200 = 0.0;
        earlyBest300 = 0.0;
        lateBest300 = 0.0;
        durability = 1.0;
        for (var k = 0; k < 7; k++) { zoneSeconds[k] = 0; }
    }

    // ------------------------------------------------------------------
    // main entry, called once per second by the data field
    // ------------------------------------------------------------------
    function update(info as Activity.Info) as Void {
        if (info == null) { return; }
        _tick++;

        var dt = 1.0;
        if (info has :timerTime && info.timerTime != null) {
            var ms = info.timerTime;
            if (_lastTimerMs >= 0) {
                dt = (ms - _lastTimerMs) / 1000.0;
                if (dt < 0.0) { dt = 0.0; }
                if (dt > 5.0) { dt = 5.0; }
            }
            _lastTimerMs = ms;
        }

        if (info has :elapsedTime && info.elapsedTime != null) {
            elapsed = (info.elapsedTime / 1000).toNumber();   // ms -> s
        }

        var p = 0.0;
        hasPower = false;
        if (info has :currentPower && info.currentPower != null) {
            p = info.currentPower.toFloat();
            hasPower = true;
        }
        power = p;

        _updateSpeedAndHeart(info);
        _updateTotals(info, dt);

        // Timer paused (auto-pause, stop): no accumulation, no fake samples.
        if (dt <= 0.0) {
            return;
        }

        _p[_idx] = p;
        _idx = (_idx + 1) % SAMPLE_WINDOW;
        if (_filled < SAMPLE_WINDOW) { _filled++; }
        _tape[_tapeIdx] = p;
        _tapeIdx = (_tapeIdx + 1) % TAPE_LENGTH;
        tapeIdx = _tapeIdx;

        power30 = average(30);
        powerSmooth = _smoothed(p);

        _updateTerrain(info, dt);
        _updateNp(p);
        _updateWbal(p, dt);
        _updateZones();
        _updateMmp();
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
        return v;
    }

    hidden function _updateSpeedAndHeart(info as Activity.Info) as Void {
        if (info has :currentSpeed && info.currentSpeed != null) {
            speedKmh = info.currentSpeed * 3.6;
        }
        if (info has :averageSpeed && info.averageSpeed != null) {
            speedAvg = info.averageSpeed * 3.6;
        }
        if (info has :currentHeartRate && info.currentHeartRate != null) {
            hr = info.currentHeartRate;
            hasHr = true;
        }
        if (info has :averageHeartRate && info.averageHeartRate != null) {
            hrAvg = info.averageHeartRate;
        }
        if (info has :currentCadence && info.currentCadence != null) {
            cadence = info.currentCadence;
        }
    }

    hidden function _updateTotals(info as Activity.Info, dt as Float) as Void {
        if (info has :elapsedDistance && info.elapsedDistance != null) {
            distanceKm = info.elapsedDistance / 1000.0;
        }
        // The device already integrates ascent correctly; do not double count it.
        if (info has :totalAscent && info.totalAscent != null) {
            ascent = info.totalAscent.toFloat();
        }
        if (hasPower && dt > 0.0) {
            kj += power * dt / 1000.0;
        }
    }

    hidden function _updateNp(p as Float) as Void {
        _npRing[_npIdx] = p;
        _npIdx = (_npIdx + 1) % NP_WINDOW_SAMPLES;

        var sum = 0.0;
        for (var k = 0; k < NP_WINDOW_SAMPLES; k++) {
            var v = _npRing[k];
            if (v != null) { sum += v; }
        }
        var avg30 = sum / NP_WINDOW_SAMPLES;
        _npAccum += Math.pow(avg30, 4.0);
        _npCount++;

        np = Math.pow(_npAccum / _npCount, 0.25);
        if (_cfg.ftp > 0.0) {
            var intensity = np / _cfg.ftp;
            tss = (elapsed.toFloat() * np * intensity) / (_cfg.ftp * 3600.0) * 100.0;
        }
    }

    // Skiba & Clarke (2021) / Pugh et al. (2022) differential model.
    hidden function _updateWbal(p as Float, dt as Float) as Void {
        var cp = (_cfg.cp > 0.0) ? _cfg.cp : 250.0;
        var wprime = (_cfg.wprime > 0.0) ? _cfg.wprime : 20000.0;

        if (p > cp) {
            wbal -= (p - cp) * dt;
        } else {
            _subSum += p;
            _subCount++;
            var meanSub = _subSum / _subCount;
            var dcp = cp - meanSub;
            if (dcp < 0.0) { dcp = 0.0; }
            var tau = 546.0 * Math.pow(2.718281828, -0.01 * dcp) + 316.0;
            wbal = wprime - (wprime - wbal) * Math.pow(2.718281828, -dt / tau);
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
        zone = _cfg.zoneOf(powerSmooth);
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
        if (_filled >= 60) {
            var m60 = average(60);
            if (m60 > best60) { best60 = m60; }
        }
        if (_tick % 15 == 0) {
            if (_filled >= 300) {
                var m300 = average(300);
                if (m300 > best300) { best300 = m300; }
                if (kj < 1000.0 && m300 > earlyBest300) { earlyBest300 = m300; }
                if (kj > DURABILITY_KJ && m300 > lateBest300) { lateBest300 = m300; }
            }
            if (_filled >= 1200) {
                var m1200 = average(1200);
                if (m1200 > best1200) { best1200 = m1200; }
            }
        }
        if (earlyBest300 > 0.0 && lateBest300 > 0.0) {
            durability = lateBest300 / earlyBest300;
        }
    }

    // Frayn equations: substrate oxidation estimated from power.
    // Same constants as coach/aicoach/model.py (docs/03-science.md).
    hidden function _updateFuel() as Void {
        if (!hasPower) {
            choGh = 0.0;
            fatGh = 0.0;
            return;
        }
        var cp = (_cfg.cp > 0.0) ? _cfg.cp : 250.0;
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
        if (info has :altitude && info.altitude != null) {
            altitude = info.altitude;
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

    hidden function _updateLap(p as Float) as Void {
        lapTime++;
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
        lapTime = 0;
        lapPower = 0.0;
        _lapPowerSum = 0.0;
        _lapSamples = 0;
        lapNumber++;
    }
}
