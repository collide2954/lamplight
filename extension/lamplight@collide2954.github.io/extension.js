// SPDX-License-Identifier: GPL-3.0-or-later
//
// The Keep Awake toggle in Quick Settings. The toggle holds no state of its own: it reads the
// block from the actions of Lamplight over D-Bus, and the settings from GSettings. A click
// sends an action to Lamplight, and D-Bus starts Lamplight when it does not run.

import Gio from 'gi://Gio';
import GLib from 'gi://GLib';
import GObject from 'gi://GObject';

import {Extension, gettext as _} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Main from 'resource:///org/gnome/shell/ui/main.js';
import * as PopupMenu from 'resource:///org/gnome/shell/ui/popupMenu.js';
import {QuickMenuToggle, SystemIndicator} from 'resource:///org/gnome/shell/ui/quickSettings.js';

const APP_ID = 'io.github.collide2954.Lamplight';
const APP_PATH = '/io/github/collide2954/Lamplight';
const ICON = `${APP_ID}-symbolic`;

// The lengths in the menu, in minutes. 0 keeps the computer awake until the toggle is turned off.
const LENGTHS = [
    [0, () => _('Until Turned Off')],
    [30, () => _('30 Minutes')],
    [60, () => _('1 Hour')],
    [120, () => _('2 Hours')],
    [240, () => _('4 Hours')],
];

const KeepAwakeToggle = GObject.registerClass(
class KeepAwakeToggle extends QuickMenuToggle {
    _init(settings) {
        super._init({
            title: _('Keep Awake'),
            iconName: ICON,
            menuButtonAccessibleName: _('Open Keep Awake menu'),
        });
        this._settings = settings;
        this._actions = null;

        this.menu.setHeader(ICON, _('Keep Awake'));
        this._lengthItems = new Map();
        for (const [minutes, label] of LENGTHS) {
            const item = new PopupMenu.PopupMenuItem(label());
            item.connect('activate', () =>
                this._activate('start-for', GLib.Variant.new_uint32(minutes)));
            this._lengthItems.set(minutes, item);
            this.menu.addMenuItem(item);
        }
        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());

        this._screenItem = new PopupMenu.PopupSwitchMenuItem(_('Keep Screen On'), false);
        this._screenItem.connect('toggled', (item, on) =>
            this._settings.set_string('prevent', on ? 'idle-and-suspend' : 'suspend'));
        this.menu.addMenuItem(this._screenItem);
        this._lidItem = new PopupMenu.PopupSwitchMenuItem(_('Stay Awake With Lid Closed'), false);
        this._lidItem.connect('toggled', (item, on) =>
            this._settings.set_boolean('lid-closed', on));
        this.menu.addMenuItem(this._lidItem);

        this.menu.addMenuItem(new PopupMenu.PopupSeparatorMenuItem());
        this.menu.addSettingsAction(_('Lamplight Settings'), `${APP_ID}.desktop`);

        this.connect('clicked', () => this._activate('awake', null));
        this._settings.connectObject('changed', () => this._sync(), this);

        // Only watch the name, so that the toggle does not start Lamplight.
        this._watch = Gio.bus_watch_name(Gio.BusType.SESSION, APP_ID,
            Gio.BusNameWatcherFlags.NONE,
            connection => this._appeared(connection),
            () => this._vanished());
        this._sync();
    }

    _appeared(connection) {
        this._actions = Gio.DBusActionGroup.get(connection, APP_ID, APP_PATH);
        this._actions.connectObject(
            'action-added', () => this._sync(),
            'action-state-changed', () => this._sync(),
            this);
        // The group reads the actions on its first use.
        this._actions.list_actions();
        this._sync();
    }

    _vanished() {
        this._actions?.disconnectObject(this);
        this._actions = null;
        this._sync();
    }

    _activate(name, parameter) {
        const parameters = parameter ? [new GLib.Variant('v', parameter)] : [];
        Gio.DBus.session.call(APP_ID, APP_PATH, 'org.freedesktop.Application', 'ActivateAction',
            new GLib.Variant('(sava{sv})', [name, parameters, {}]),
            null, Gio.DBusCallFlags.NONE, -1, null,
            (connection, result) => {
                try {
                    connection.call_finish(result);
                } catch (error) {
                    console.error(`Lamplight: ${error.message}`);
                }
            });
    }

    _state(name) {
        if (!this._actions?.has_action(name))
            return null;
        return this._actions.get_action_state(name)?.unpack() ?? null;
    }

    _sync() {
        const awake = this._state('awake') === true;
        this.checked = awake;
        this.subtitle = awake ? this._state('status') : null;

        // The menu marks the length of the block that runs.
        const ending = this._settings.get_string('ending');
        const length = this._settings.get_boolean('length-custom')
            ? -1 : this._settings.get_uint('length');
        for (const [minutes, item] of this._lengthItems) {
            const current = awake &&
                ((minutes === 0 && ending === 'manual') ||
                 (minutes === length && ending === 'length'));
            item.setOrnament(current ? PopupMenu.Ornament.CHECK : PopupMenu.Ornament.NONE);
        }
        this._screenItem.setToggleState(
            this._settings.get_string('prevent') === 'idle-and-suspend');
        this._lidItem.setToggleState(this._settings.get_boolean('lid-closed'));
    }

    destroy() {
        Gio.bus_unwatch_name(this._watch);
        this._vanished();
        super.destroy();
    }
});

const KeepAwakeIndicator = GObject.registerClass(
class KeepAwakeIndicator extends SystemIndicator {
    _init(settings) {
        super._init();
        this.quickSettingsItems.push(new KeepAwakeToggle(settings));
    }

    destroy() {
        this.quickSettingsItems.forEach(item => item.destroy());
        super.destroy();
    }
});

export default class LamplightExtension extends Extension {
    enable() {
        // Without the schema, Lamplight is not installed, and the toggle would do nothing.
        const schema = Gio.SettingsSchemaSource.get_default()?.lookup(APP_ID, true);
        if (!schema) {
            console.warn('Lamplight is not installed, so the Keep Awake toggle stays hidden');
            return;
        }
        this._indicator = new KeepAwakeIndicator(new Gio.Settings({settings_schema: schema}));
        Main.panel.statusArea.quickSettings.addExternalIndicator(this._indicator);
    }

    disable() {
        this._indicator?.destroy();
        this._indicator = null;
    }
}
