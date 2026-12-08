//! Auto-update checks and installers are permanently disabled in Rustza.

#![allow(dead_code)]

use crate::icons::Icon;
use crate::state::{AppState, InlineAction, Notice, NoticeAction};
use crate::version::VERSION;
use poni_core::geom::{palette, Color};
use poni_core::update::{Download, Release};
use std::path::PathBuf;

pub struct Updater;

impl Updater {
    pub fn start(_path: PathBuf, st: &mut AppState, _now: u64) -> Self {
        st.update = Default::default();
        Self
    }

    pub fn due_in(&self, _now: u64) -> Option<u64> {
        None
    }

    pub fn begin(&mut self) {}

    pub fn ask(&mut self, _now: u64) -> bool {
        false
    }

    pub fn checked(&mut self, st: &mut AppState, _r: Result<Release, String>, _now: u64) -> bool {
        st.update = Default::default();
        false
    }

    pub fn seen(&mut self, _st: &mut AppState) {}

    pub fn want_setup(&mut self, _st: &mut AppState) -> Option<(Download, PathBuf)> {
        None
    }

    pub fn fetched(&mut self, st: &mut AppState, _r: Result<PathBuf, String>) -> bool {
        st.update = Default::default();
        false
    }

    pub fn ready_setup(&self, _st: &AppState) -> Option<(PathBuf, Download)> {
        None
    }

    #[cfg(target_os = "macos")]
    pub fn downloaded(&self, _st: &AppState) -> Option<PathBuf> {
        None
    }

    pub fn install_on_next_start(&mut self, _st: &mut AppState) {}

    pub fn download_page(&self, _st: &AppState) -> Option<String> {
        None
    }

    pub fn announce(&mut self, _st: &mut AppState, _free: bool) -> bool {
        false
    }
}

/// The menu's line about new versions (always `None` in Rustza).
#[derive(Clone, Debug, PartialEq)]
pub enum UpdateLine {
    None,
    Check,
    Offer(String),
}

/// Auto-updates are disabled: always returns `UpdateLine::None`.
pub fn menu_line(_st: &AppState, _looks: bool) -> UpdateLine {
    UpdateLine::None
}

/// Auto-updates are disabled: never installs pending updates on start.
pub fn pending_install() -> bool {
    false
}

/// Notice constructor kept for selftest scenes.
pub fn new_version_notice(rel: &Release, accent: Color, until: f64) -> Notice {
    Notice {
        icon: Icon::Download,
        color: accent,
        title: "Update available".into(),
        title_dim: rel.version.clone(),
        subtitle: rel.headline.clone(),
        until,
        action: Some(NoticeAction::OpenUpdate),
        inline: Some(InlineAction::Hide),
        reveal: None,
    }
}

/// Notice constructor kept for selftest scenes.
pub fn updated_notice(headline: Option<String>, until: f64) -> Notice {
    Notice {
        icon: Icon::CheckCircle,
        color: palette::GREEN,
        title: format!("Updated to {VERSION}"),
        title_dim: String::new(),
        subtitle: headline.unwrap_or_else(|| "See what's new in this version".into()),
        until,
        action: None,
        inline: Some(InlineAction::WhatsNew),
        reveal: None,
    }
}

/// Unix seconds now.
pub fn unix_now() -> u64 {
    std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(0, |d| d.as_secs())
}

#[cfg(all(test, windows))]
mod tests {
    use super::*;
    use poni_core::settings::Settings;
    use poni_core::store::Store;

    #[test]
    fn auto_updater_stays_disabled() {
        let mut st = AppState::new(Settings::default(), Store::default());
        st.update.looks = true;
        let mut u = Updater::start(PathBuf::from("unused-update.json"), &mut st, 100);
        assert!(!st.update.looks);
        assert!(st.update.offer.is_none());
        assert_eq!(u.due_in(100), None);
        assert!(!u.ask(100));
        assert!(u.want_setup(&mut st).is_none());
        assert!(u.ready_setup(&st).is_none());
        assert!(!u.announce(&mut st, true));
        assert_eq!(menu_line(&st, true), UpdateLine::None);
        assert!(!pending_install());
        assert!(crate::services::update::install(std::path::Path::new("x.exe"), &Download { url: String::new(), size: 0, sha256: String::new() }).is_err());
    }
}
