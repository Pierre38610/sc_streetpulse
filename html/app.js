(() => {
  'use strict';

  const TICK_STEP_DEG = 15;
  const TICK_WIDTH_PX = 32;
  const FULL_CYCLE_TICKS = 360 / TICK_STEP_DEG; // 24 ticks per 360 deg
  const FULL_CYCLE_PX = FULL_CYCLE_TICKS * TICK_WIDTH_PX; // 768px

  const CARDINAL_BY_DEG = {
    0: 'N',
    45: 'NE',
    90: 'E',
    135: 'SE',
    180: 'S',
    225: 'SW',
    270: 'W',
    315: 'NW'
  };

  const els = {
    root: document.getElementById('hud-root'),
    compassModule: document.getElementById('compass-module'),
    compassTrack: document.getElementById('compass-track'),
    compassCardinal: document.getElementById('compass-cardinal'),
    compassDegrees: document.getElementById('compass-degrees'),
    streetName: document.getElementById('street-name'),
    crossingName: document.getElementById('crossing-name'),
    zoneName: document.getElementById('zone-name'),
    vehicleModule: document.getElementById('vehicle-module'),
    vehicleFrame: document.querySelector('.vehicle-frame'),
    limitReadout: document.getElementById('limit-readout'),
    speedValue: document.getElementById('speed-value'),
    speedUnit: document.getElementById('speed-unit'),
    rpmPct: document.getElementById('rpm-pct'),
    rpmSegments: Array.from(document.querySelectorAll('#rpm-bar .rpm-seg')),
    gearValue: document.getElementById('gear-value'),
    fuelValue: document.getElementById('fuel-value'),
    fuelFill: document.getElementById('fuel-fill'),
    seatbeltCell: document.getElementById('seatbelt-cell'),
    seatbeltLabel: document.getElementById('seatbelt-label'),
    speedCell: document.getElementById('speed-cell'),
    speedStatusLabel: document.getElementById('speed-status-label')
  };

  let showCompassBar = true;

  function buildCompassTrack() {
    const frag = document.createDocumentFragment();
    // Render 3 full 360-degree cycles (-360..720) so center translation never exposes an edge
    for (let cycle = 0; cycle < 3; cycle++) {
      for (let i = 0; i < FULL_CYCLE_TICKS; i++) {
        const deg = i * TICK_STEP_DEG;
        const tick = document.createElement('div');
        const cardinal = CARDINAL_BY_DEG[deg];
        const isMajor = deg % 30 === 0;

        tick.className = 'compass-tick';
        if (isMajor || cardinal) tick.classList.add('is-major');
        if (cardinal) tick.classList.add('is-cardinal');
        if (deg === 0) tick.classList.add('is-north');

        const label = document.createElement('span');
        label.className = 'compass-tick-label';
        if (cardinal) {
          label.textContent = cardinal;
        } else if (deg % 30 === 0) {
          label.textContent = String(deg).padStart(3, '0');
        } else {
          label.textContent = '';
        }

        tick.appendChild(label);
        frag.appendChild(tick);
      }
    }
    els.compassTrack.appendChild(frag);
  }

  function updateCompass(heading, cardinal) {
    const clamped = ((Number(heading) || 0) % 360 + 360) % 360;
    const viewportWidth = els.compassTrack.parentElement
      ? els.compassTrack.parentElement.clientWidth || 340
      : 340;
    // Middle cycle starts at FULL_CYCLE_PX; tick center sits at TICK_WIDTH_PX / 2
    const pxPerDeg = TICK_WIDTH_PX / TICK_STEP_DEG;
    const targetX = FULL_CYCLE_PX + clamped * pxPerDeg + TICK_WIDTH_PX / 2;
    const translateX = Math.round(viewportWidth / 2 - targetX);

    els.compassTrack.style.transform = `translate3d(${translateX}px, 0, 0)`;
    els.compassCardinal.textContent = cardinal || 'N';
    els.compassDegrees.textContent = String(Math.round(clamped) % 360).padStart(3, '0');
  }

  function applyConfig(data) {
    if (data.accent === 'mono' || data.accent === 'amber') {
      document.body.dataset.accent = data.accent;
    }
    if (data.clusterPosition === 'bottom-left' || data.clusterPosition === 'bottom-right') {
      document.body.dataset.position = data.clusterPosition;
    }
    if (typeof data.showCompassBar === 'boolean') {
      showCompassBar = data.showCompassBar;
      els.compassModule.classList.toggle('is-hidden', !showCompassBar);
    }
    if (data.unit) {
      els.speedUnit.textContent = data.unit === 'mph' ? 'MPH' : 'KM/H';
    }
  }

  function applyVisibility(visible, inVehicle) {
    els.root.classList.toggle('is-hidden', !visible);
    els.compassModule.classList.toggle('is-hidden', !visible || !showCompassBar);
    els.vehicleModule.classList.toggle('is-hidden', !visible || !inVehicle);
  }

  function applyTelemetry(data) {
    const inVehicle = Boolean(data.inVehicle);
    els.vehicleModule.classList.toggle('is-hidden', !inVehicle);

    updateCompass(data.heading, data.cardinal);

    els.streetName.textContent = data.street || 'UNNAMED ROAD';
    els.crossingName.textContent = data.crossing ? `/ ${data.crossing}` : '';
    els.zoneName.textContent = data.zone || 'SAN ANDREAS';

    if (!inVehicle) {
      return;
    }

    const speedNum = Math.max(0, Math.round(Number(data.speed) || 0));
    els.speedValue.textContent = String(speedNum).padStart(3, '0');
    els.speedUnit.textContent = data.unit === 'mph' ? 'MPH' : 'KM/H';

    const overspeed = Boolean(data.overspeed);
    const seatbeltAlert = Boolean(data.seatbeltAlert);
    const anyAlert = overspeed || seatbeltAlert;

    els.speedValue.classList.toggle('is-overspeed', overspeed);
    els.vehicleFrame.classList.toggle('is-alert', anyAlert);

    if (data.speedWarningEnabled && data.speedLimit > 0) {
      els.limitReadout.textContent = `LIM ${data.speedLimit}`;
      els.limitReadout.classList.toggle('is-overspeed', overspeed);
    } else {
      els.limitReadout.textContent = 'LIM --';
      els.limitReadout.classList.remove('is-overspeed');
    }

    // 12-segment RPM meter
    const rpm = Math.max(0, Math.min(1, Number(data.rpm) || 0));
    if (els.rpmPct) {
      els.rpmPct.textContent = `${String(Math.round(rpm * 100)).padStart(2, '0')}%`;
    }
    const litCount = Math.round(rpm * els.rpmSegments.length);
    for (let i = 0; i < els.rpmSegments.length; i++) {
      els.rpmSegments[i].classList.toggle('is-lit', i < litCount);
    }

    // Gear & Fuel
    const rawGear = String(data.gear || 'N');
    els.gearValue.textContent = /^\d$/.test(rawGear) ? `0${rawGear}` : rawGear;

    const fuel = Math.max(0, Math.min(100, Math.round(Number(data.fuel) || 0)));
    els.fuelValue.textContent = `${fuel}%`;
    els.fuelFill.style.transform = `scaleX(${(fuel / 100).toFixed(2)})`;
    els.fuelFill.classList.toggle('is-low', fuel <= 15);

    // Seatbelt status cell
    els.seatbeltCell.className = 'status-cell';
    if (!data.seatbeltSupported) {
      els.seatbeltCell.classList.add('is-disabled');
      els.seatbeltLabel.textContent = 'BELT N/A';
    } else if (data.seatbeltOn) {
      els.seatbeltCell.classList.add('is-ok');
      els.seatbeltLabel.textContent = 'BELT LOCKED';
    } else if (seatbeltAlert) {
      els.seatbeltCell.classList.add('is-alert');
      els.seatbeltLabel.textContent = 'UNBUCKLED';
    } else {
      els.seatbeltCell.classList.add('is-warn');
      els.seatbeltLabel.textContent = 'BELT OPEN';
    }

    // Speed limit status cell
    els.speedCell.className = 'status-cell';
    if (!data.speedWarningEnabled) {
      els.speedCell.classList.add('is-disabled');
      els.speedStatusLabel.textContent = 'LIMIT OFF';
    } else if (overspeed) {
      els.speedCell.classList.add('is-alert');
      els.speedStatusLabel.textContent = 'OVERSPEED';
    } else {
      els.speedCell.classList.add('is-standby');
      els.speedStatusLabel.textContent = 'IN LIMIT';
    }
  }

  buildCompassTrack();

  window.addEventListener('message', (event) => {
    const payload = event.data;
    if (!payload || typeof payload !== 'object') return;

    if (payload.action === 'configure') {
      applyConfig(payload);
    } else if (payload.action === 'visibility') {
      applyVisibility(Boolean(payload.visible), Boolean(payload.inVehicle));
    } else if (payload.action === 'telemetry') {
      applyTelemetry(payload);
    }
  });

  // Optional browser preview mode (?preview=1 or ?preview=alert or ?preview=mph or ?preview=foot)
  const params = new URLSearchParams(window.location.search);
  const previewMode = params.get('preview');
  if (previewMode) {
    applyConfig({
      accent: params.get('accent') || 'amber',
      clusterPosition: params.get('pos') || 'bottom-right',
      showCompassBar: true,
      unit: previewMode === 'mph' ? 'mph' : 'kmh'
    });

    if (previewMode === 'foot') {
      applyVisibility(true, false);
      applyTelemetry({
        inVehicle: false,
        heading: 42,
        cardinal: 'NE',
        street: 'ALTA ST',
        crossing: 'POWER ST',
        zone: 'PILLBOX HILL'
      });
    } else if (previewMode === 'alert') {
      applyVisibility(true, true);
      applyTelemetry({
        inVehicle: true,
        heading: 312,
        cardinal: 'NW',
        street: 'DEL PERRO FWY',
        crossing: 'MORNINGWOOD BLVD',
        zone: 'DEL PERRO',
        speed: 148,
        unit: 'kmh',
        rpm: 0.92,
        gear: '5',
        fuel: 14,
        seatbeltSupported: true,
        seatbeltOn: false,
        seatbeltAlert: true,
        overspeed: true,
        speedLimit: 80,
        speedWarningEnabled: true
      });
    } else if (previewMode === 'mph') {
      applyVisibility(true, true);
      applyTelemetry({
        inVehicle: true,
        heading: 96,
        cardinal: 'E',
        street: 'GREAT OCEAN HWY',
        crossing: 'CHUMASH PLAZA',
        zone: 'CHUMASH',
        speed: 68,
        unit: 'mph',
        rpm: 0.62,
        gear: '4',
        fuel: 63,
        seatbeltSupported: true,
        seatbeltOn: true,
        seatbeltAlert: false,
        overspeed: false,
        speedLimit: 75,
        speedWarningEnabled: true
      });
    } else {
      applyVisibility(true, true);
      applyTelemetry({
        inVehicle: true,
        heading: 344,
        cardinal: 'N',
        street: 'DEL PERRO FWY',
        crossing: 'MORNINGWOOD BLVD',
        zone: 'MORNINGWOOD',
        speed: 112,
        unit: 'kmh',
        rpm: 0.74,
        gear: '4',
        fuel: 74,
        seatbeltSupported: true,
        seatbeltOn: true,
        seatbeltAlert: false,
        overspeed: false,
        speedLimit: 120,
        speedWarningEnabled: true
      });
    }
  }
})();
