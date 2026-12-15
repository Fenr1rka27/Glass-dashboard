/*
    Glass Motion: Into the Dock
    Minimizing shrinks the window and flies it into its icon in the dock or
    taskbar (the icon geometry the task manager reports); restoring springs it
    back out. Without an icon it sinks to the bottom of the screen.
    SPDX-License-Identifier: GPL-2.0-or-later
*/
"use strict";

class IntoTheDock {
    constructor() {
        effect.configChanged.connect(this.loadConfig.bind(this));
        effects.windowAdded.connect(this.watch.bind(this));
        effects.stackingOrder.forEach(this.watch.bind(this));
        this.loadConfig();
    }

    loadConfig() {
        this.duration = animationTime(effect.readConfig("Duration", 380) || 380);
        this.bouncy = effect.readConfig("Bouncy", true);
    }

    watch(window) {
        if (!window || window.glassDockWatched)
            return;
        window.glassDockWatched = true;
        window.minimizedChanged.connect(() => {
            if (window.minimized) this.minimize(window);
            else this.restore(window);
        });
    }

    // where the window goes: centre offset and scale towards its icon
    target(window) {
        const g = window.geometry;
        let icon = window.iconGeometry;
        if (!icon || icon.width <= 0 || icon.height <= 0) {
            let area;
            try {
                area = effects.clientArea(KWin.ScreenArea, window);
            } catch (e) {
                area = { y: g.y, height: g.height + 300 };
            }
            icon = { x: g.x + g.width / 2 - 24, y: area.y + area.height - 48, width: 48, height: 48 };
        }
        return {
            dx: (icon.x + icon.width / 2) - (g.x + g.width / 2),
            dy: (icon.y + icon.height / 2) - (g.y + g.height / 2),
            scale: Math.max(0.02, Math.min(icon.width / Math.max(1, g.width), icon.height / Math.max(1, g.height)))
        };
    }

    stop(window) {
        if (window.glassDockAnim) {
            cancel(window.glassDockAnim);
            delete window.glassDockAnim;
        }
    }

    minimize(window) {
        if (effects.hasActiveFullScreenEffect || !effect.grab(window, Effect.WindowMinimizedGrabRole))
            return;
        this.stop(window);
        const t = this.target(window);
        window.glassDockAnim = animate({
            window: window,
            duration: this.duration,
            curve: QEasingCurve.InOutCubic,
            animations: [
                { type: Effect.Scale, to: t.scale },
                { type: Effect.Translation, to: { value1: t.dx, value2: t.dy } },
                { type: Effect.Opacity, to: 0, curve: QEasingCurve.InQuad }
            ]
        });
    }

    restore(window) {
        if (effects.hasActiveFullScreenEffect || !effect.grab(window, Effect.WindowUnminimizedGrabRole))
            return;
        this.stop(window);
        const t = this.target(window);
        window.glassDockAnim = animate({
            window: window,
            duration: this.duration,
            curve: this.bouncy ? QEasingCurve.OutBack : QEasingCurve.OutCubic,
            animations: [
                { type: Effect.Scale, from: t.scale },
                { type: Effect.Translation, from: { value1: t.dx, value2: t.dy }, curve: QEasingCurve.OutCubic },
                { type: Effect.Opacity, from: 0, curve: QEasingCurve.OutQuad }
            ]
        });
    }
}

new IntoTheDock();
