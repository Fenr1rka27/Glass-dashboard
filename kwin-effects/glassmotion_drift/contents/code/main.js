/*
    Glass Motion: Drift
    Menus, popups and tooltips fade in while drifting a few pixels into place,
    and fade out quickly.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
"use strict";

class Drift {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effects.windowAdded.connect(this.onAdded.bind(this));
        effects.windowClosed.connect(this.onClosed.bind(this));
        this.loadConfig();
    }

    loadConfig() {
        this.duration = animationTime(effect.readConfig("Duration", 180) || 180);
        this.distance = effect.readConfig("Distance", 8);
    }

    animatable(window) {
        return !effects.hasActiveFullScreenEffect && window.visible
            && window.canBeAnimatedByPopupOpenCloseEffect;
    }

    // menus that open downward drift down, everything else drifts up
    direction(window) {
        return (window.dropdownMenu || window.popupMenu) ? -1 : 1;
    }

    onAdded(window) {
        if (!this.animatable(window) || !effect.grab(window, Effect.WindowAddedGrabRole))
            return;
        const d = window.tooltip ? Math.round(this.distance / 2) : this.distance;
        window.driftIn = animate({
            window: window,
            duration: this.duration,
            curve: QEasingCurve.OutCubic,
            animations: [
                { type: Effect.Opacity, from: 0 },
                { type: Effect.Translation, from: { value1: 0, value2: d * this.direction(window) } }
            ]
        });
    }

    onClosed(window) {
        if (!this.animatable(window) || window.skipsCloseAnimation
                || !effect.grab(window, Effect.WindowClosedGrabRole))
            return;
        if (window.driftIn) {
            cancel(window.driftIn);
            delete window.driftIn;
        }
        animate({
            window: window,
            duration: Math.round(this.duration * 0.7),
            curve: QEasingCurve.InQuad,
            animations: [{ type: Effect.Opacity, to: 0 }]
        });
    }
}

new Drift();
