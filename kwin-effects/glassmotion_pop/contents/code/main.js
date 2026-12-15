/*
    Glass Motion: Icy Pop
    Windows rise in with a soft overshoot, starting slightly bright ("frosted")
    and clearing up; closing windows sink a little and fade out.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
"use strict";

class IcyPop {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effect.animationEnded.connect(this.cleanup.bind(this));
        effects.windowAdded.connect(this.onAdded.bind(this));
        effects.windowClosed.connect(this.onClosed.bind(this));
        effects.windowDataChanged.connect(this.onDataChanged.bind(this));
        this.loadConfig();
    }

    loadConfig() {
        this.inDuration = animationTime(effect.readConfig("Duration", 320) || 320);
        this.outDuration = animationTime(effect.readConfig("CloseDuration", 220) || 220);
        this.inScale = effect.readConfig("InScale", 0.86);
        this.outScale = effect.readConfig("OutScale", 0.92);
        this.rise = effect.readConfig("Rise", 28);
        this.bouncy = effect.readConfig("Bouncy", true);
        this.frost = effect.readConfig("Frost", 0.25);
    }

    cleanup(window) {
        window.setData(Effect.WindowForceBlurRole, null);
    }

    animatable(window) {
        return !effects.hasActiveFullScreenEffect && window.visible
            && window.canBeAnimatedByToplevelOpenCloseEffect;
    }

    onAdded(window) {
        if (!this.animatable(window) || effect.isGrabbed(window, Effect.WindowAddedGrabRole))
            return;
        window.setData(Effect.WindowForceBlurRole, true);
        const anims = [
            { type: Effect.Scale, from: this.inScale, curve: this.bouncy ? QEasingCurve.OutBack : QEasingCurve.OutCubic },
            { type: Effect.Opacity, from: 0, curve: QEasingCurve.OutCubic },
            { type: Effect.Translation, from: { value1: 0, value2: this.rise }, curve: QEasingCurve.OutCubic }
        ];
        if (this.frost > 0)
            anims.push({ type: Effect.Brightness, from: 1 + this.frost, curve: QEasingCurve.OutQuad });
        window.icyPopIn = animate({ window: window, duration: this.inDuration, animations: anims });
    }

    onClosed(window) {
        if (!this.animatable(window) || window.skipsCloseAnimation
                || effect.isGrabbed(window, Effect.WindowClosedGrabRole))
            return;
        if (window.icyPopIn) {
            cancel(window.icyPopIn);
            delete window.icyPopIn;
        }
        window.setData(Effect.WindowForceBlurRole, true);
        window.icyPopOut = animate({
            window: window,
            duration: this.outDuration,
            curve: QEasingCurve.InCubic,
            animations: [
                { type: Effect.Scale, to: this.outScale },
                { type: Effect.Opacity, to: 0 },
                { type: Effect.Translation, to: { value1: 0, value2: Math.round(this.rise * 0.6) } }
            ]
        });
    }

    onDataChanged(window, role) {
        if (role === Effect.WindowAddedGrabRole && window.icyPopIn && effect.isGrabbed(window, role)) {
            cancel(window.icyPopIn);
            delete window.icyPopIn;
            this.cleanup(window);
        } else if (role === Effect.WindowClosedGrabRole && window.icyPopOut && effect.isGrabbed(window, role)) {
            cancel(window.icyPopOut);
            delete window.icyPopOut;
            this.cleanup(window);
        }
    }
}

new IcyPop();
