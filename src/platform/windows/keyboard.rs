use crate::keyboard::UnicodePacket;
use rdev::{Event, EventType};
use winapi::um::winuser::VK_PACKET;

pub(crate) fn is_unicode_packet(event: &Event) -> bool {
    rdev::is_unicode_packet_enabled() && event.platform_code == VK_PACKET as u32
}

pub(crate) fn handle_unicode_packet(event: &Event, decoder: &mut UnicodePacket) -> bool {
    const ERROR_LOG_INTERVAL: std::time::Duration = std::time::Duration::from_secs(1);
    if !rdev::is_unicode_packet_enabled() {
        return false;
    }
    // Tab/Enter use the current session, which can change before the grab owner.
    // Use the same session snapshot for permissions and sending the packet text.
    #[cfg(feature = "flutter")]
    let Some(session) = crate::flutter::get_cur_session() else {
        *decoder = Default::default();
        return false;
    };
    #[cfg(feature = "flutter")]
    if !*session.server_keyboard_enabled.read().unwrap() || session.lc.read().unwrap().view_only.v {
        *decoder = Default::default();
        return false;
    }
    if matches!(event.event_type, EventType::KeyPress(_)) {
        match decoder.decode(event.position_code) {
            Ok(Some(key_event)) => {
                #[cfg(feature = "flutter")]
                session.send_key_event(&key_event);
                #[cfg(not(feature = "flutter"))]
                crate::keyboard::send_key_event(&key_event);
            }
            Ok(None) => {}
            Err(err) => {
                hbb_common::throttled_log!(ERROR_LOG_INTERVAL, warn, "{err}");
            }
        }
    }
    true
}

/// Software such as touchpad gestures may inject keys with only a virtual key code,
/// but the peer is sent the scan code.
pub(crate) fn fill_missing_scan_code(mut event: Event) -> Event {
    use winapi::um::winuser::{VK_DELETE, VK_DOWN, VK_INSERT, VK_PRIOR};

    if event.position_code & 0xFF != 0 {
        return event;
    }
    let vk = event.platform_code as i32;
    let scan_code = rdev::vk_to_scancode(event.platform_code as _);
    event.position_code = match vk {
        // MapVirtualKeyExW returns the numpad scan codes for the navigation keys.
        VK_PRIOR..=VK_DOWN | VK_INSERT | VK_DELETE if scan_code != 0 => 0xE000 | scan_code,
        _ => scan_code,
    } as _;
    event
}

#[cfg(test)]
mod tests {
    use super::*;
    use winapi::um::winuser::{VK_BROWSER_BACK, VK_BROWSER_FORWARD, VK_LEFT, VK_LMENU, VK_RIGHT};

    fn filled_scan_code(vk: i32, scan_code: u32) -> u32 {
        fill_missing_scan_code(Event {
            time: std::time::SystemTime::now(),
            unicode: None,
            event_type: EventType::KeyPress(rdev::Key::Unknown(vk as _)),
            platform_code: vk as _,
            position_code: scan_code as _,
            usb_hid: 0,
            extra_data: 0,
        })
        .position_code as _
    }

    #[test]
    fn keys_injected_without_scan_code_get_one() {
        assert_eq!(filled_scan_code(VK_LMENU, 0), 0x38);
        assert_eq!(filled_scan_code(VK_LEFT, 0), 0xE04B);
        assert_eq!(filled_scan_code(VK_RIGHT, 0), 0xE04D);
        assert_eq!(filled_scan_code(VK_BROWSER_BACK, 0), 0xE06A);
        assert_eq!(filled_scan_code(VK_BROWSER_FORWARD, 0), 0xE069);
    }

    #[test]
    fn existing_scan_code_is_kept() {
        // Numpad 4 with Num Lock off.
        assert_eq!(filled_scan_code(VK_LEFT, 0x4B), 0x4B);
    }
}
