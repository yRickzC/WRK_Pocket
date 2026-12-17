extends RefCounted


static func enable() -> void:
	JavaScriptBridge.eval("""
		(() => {
			if (document.getElementById("pocket-landscape")) return;

			const portrait = window.matchMedia("(orientation: portrait)");
			const orientation = screen.orientation;
			const page = document.documentElement;
			const canLock = typeof orientation?.lock === "function";
			const canFullscreen = document.fullscreenEnabled && typeof page.requestFullscreen === "function";

			const notice = document.createElement("div");
			notice.id = "pocket-landscape";
			notice.setAttribute("role", "dialog");
			notice.setAttribute("aria-modal", "true");
			notice.setAttribute("aria-label", "Modo paisagem");
			notice.style.cssText = "position:fixed; inset:0; z-index:100; place-items:center; padding:24px; "
				+ "box-sizing:border-box; background:#090c12; color:#fff4e8; text-align:center; "
				+ "font:16px/1.5 system-ui,sans-serif;";

			const content = document.createElement("div");
			const message = document.createElement("p");
			const rotate = document.createElement("button");
			rotate.type = "button";
			rotate.textContent = "Girar tela";
			rotate.style.cssText = "font:inherit; min-height:44px; padding:8px 20px; cursor:pointer;";
			content.append(message, rotate);
			notice.append(content);
			document.body.append(notice);

			const showManualMessage = () => {
				message.textContent = "Vire o celular de lado para jogar. Se precisar, libere a rotação da tela.";
				rotate.hidden = true;
			};
			if (canLock && (canFullscreen || document.fullscreenElement)) {
				message.textContent = "Vire o celular de lado para jogar.";
			} else {
				showManualMessage();
			}

			const updateNotice = () => {
				const wasVisible = notice.style.display === "grid";
				notice.style.display = portrait.matches ? "grid" : "none";
				if (wasVisible && !portrait.matches) {
					document.getElementById("canvas")?.focus({ preventScroll: true });
				}
			};
			portrait.addEventListener("change", updateNotice);
			updateNotice();

			rotate.addEventListener("click", async () => {
				rotate.disabled = true;
				try {
					if (!document.fullscreenElement) {
						await page.requestFullscreen();
					}
					await orientation.lock("landscape");
				} catch {
					showManualMessage();
				} finally {
					rotate.disabled = false;
				}
				updateNotice();
			});

			// Browsers that allow an immediate lock need no tap.
			if (canLock) orientation.lock("landscape").catch(() => {});
		})();
	""", true)
