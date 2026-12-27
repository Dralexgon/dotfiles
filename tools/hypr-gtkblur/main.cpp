// gtkblur: a Hyprland plugin giving GTK4 windows their blur back.
//
// GTK 4.24 creates an ext-background-effect-v1 object for each window, but only sends a blur region
// when the app's CSS uses backdrop-filter. Hyprland (0.57) reads "effect without a region" as "no blur",
// so translucent GTK4 windows show what is behind them sharp. This clears Hyprland's flag on the
// windows whose region is empty, so they get the normal decoration:blur, no_blur rules included.
// Windows that do send a region keep it, and layers (bars, launchers...) are left alone.

#include <hyprland/src/plugins/PluginAPI.hpp>
#include <hyprland/src/event/EventBus.hpp>
#include <hyprland/src/desktop/state/WindowState.hpp>
#include <hyprland/src/desktop/view/WLSurface.hpp>
#include <hyprland/src/desktop/view/window/Window.hpp>
#include <hyprland/src/render/Renderer.hpp>

#include <stdexcept>

namespace {
    CHyprSignalListener g_preListener;
    CHyprSignalListener g_closeListener;

    void restoreBlur(const PHLWINDOW& window) {
        if (!window)
            return;
        const auto surface = window->wlSurface();
        if (surface && surface->m_hasBackgroundEffect && surface->m_blurRegion.empty())
            surface->m_hasBackgroundEffect = false;
    }

    void damageAll() {
        for (const auto& window : Desktop::windowState()->windows()) {
            if (window)
                g_pHyprRenderer->damageWindow(window);
        }
    }
}

APICALL EXPORT std::string PLUGIN_API_VERSION() {
    return HYPRLAND_API_VERSION;
}

APICALL EXPORT PLUGIN_DESCRIPTION_INFO PLUGIN_INIT(HANDLE handle) {
    const std::string HASH        = __hyprland_api_get_hash();
    const std::string CLIENT_HASH = __hyprland_api_get_client_hash();
    if (HASH != CLIENT_HASH) {
        HyprlandAPI::addNotification(handle, "[gtkblur] built for another Hyprland version, not loading", CHyprColor{1.0, 0.2, 0.2, 1.0}, 5000);
        throw std::runtime_error("[gtkblur] version mismatch");
    }

    // Hyprland sets the flag again on every commit of the window, so clear it before each frame
    g_preListener = Event::bus()->m_events.render.pre.listen([](PHLMONITOR) {
        for (const auto& window : Desktop::windowState()->windows())
            restoreBlur(window);
    });

    // The closing animation decides on its blur right after this event, outside of a frame
    g_closeListener = Event::bus()->m_events.window.close.listen([](PHLWINDOW window) { restoreBlur(window); });

    damageAll();

    return {"gtkblur", "Blur behind GTK4 windows", "Dralexgon", "1.0"};
}

APICALL EXPORT void PLUGIN_EXIT() {
    g_preListener.reset();
    g_closeListener.reset();
}
