const details_reaction = {
	healthy: {
		name: "Healthy",
		detail: "All available checks look normal.",
		title: "Kagari, currently healthy",
	},
	overheated: {
		name: "Overheated",
		detail: "Sustained hardware thermal pressure needs attention.",
		title: "Kagari, reacting to sustained thermal pressure",
	},
	fanBoost: {
		name: "Fan Boost",
		detail: "Available fan readings show the Mac working hard.",
		title: "Kagari, reacting to a fan boost",
	},
	memoryPressure: {
		name: "Memory Pressure",
		detail: "Memory use has crossed Kagari's pressure threshold.",
		title: "Kagari, reacting to memory pressure",
	},
	lowBattery: {
		name: "Low Battery",
		detail: "Battery is low and the Mac is not charging.",
		title: "Kagari, reacting to low battery",
	},
	recovery: {
		name: "Recovery",
		detail: "The pressure has passed. Kagari is cooling down.",
		title: "Kagari, recovering",
	},
};

const element_demo = document.querySelector("#reaction-demo");
const elements_reaction = document.querySelectorAll("[data-reaction-option]");
const element_name = document.querySelector(".reaction-name");
const element_detail = document.querySelector(".reaction-detail");
const element_title = document.querySelector("#kagari-character-title");
const element_character = document.querySelector(".kagari-character");
const element_flick = document.querySelector(".flick-control");
const element_menu = document.querySelector(".menu-toggle");
const element_nav = document.querySelector("#nav-links");
const media_motion = window.matchMedia("(prefers-reduced-motion: reduce)");

function setReaction(name_reaction) {
	const detail_reaction = details_reaction[name_reaction];
	if (!detail_reaction || !element_demo) {
		return;
	}

	element_demo.dataset.reaction = name_reaction;
	element_name.textContent = detail_reaction.name;
	element_detail.textContent = detail_reaction.detail;
	element_title.textContent = detail_reaction.title;

	elements_reaction.forEach((element_button) => {
		const is_selected =
			element_button.dataset.reactionOption === name_reaction;
		element_button.setAttribute("aria-pressed", String(is_selected));
	});
}

function flickCrown() {
	if (!element_character || media_motion.matches) {
		return;
	}

	element_character.classList.remove("is-flicking");
	window.requestAnimationFrame(() => {
		element_character.classList.add("is-flicking");
	});
}

function updateEyes(event_pointer) {
	if (!element_demo || !element_character || media_motion.matches) {
		return;
	}

	const rect_demo = element_demo.getBoundingClientRect();
	const ratio_x = (event_pointer.clientX - rect_demo.left) / rect_demo.width - 0.5;
	const ratio_y = (event_pointer.clientY - rect_demo.top) / rect_demo.height - 0.5;
	const offset_x = Math.max(-6, Math.min(6, ratio_x * 12));
	const offset_y = Math.max(-4, Math.min(4, ratio_y * 8));

	element_character.style.setProperty("--eye-x", `${offset_x}px`);
	element_character.style.setProperty("--eye-y", `${offset_y}px`);
}

function resetEyes() {
	if (!element_character) {
		return;
	}

	element_character.style.setProperty("--eye-x", "0px");
	element_character.style.setProperty("--eye-y", "0px");
}

function toggleMenu() {
	if (!element_menu || !element_nav) {
		return;
	}

	const is_open = element_menu.getAttribute("aria-expanded") === "true";
	element_menu.setAttribute("aria-expanded", String(!is_open));
	element_nav.classList.toggle("is-open", !is_open);
}

function closeMenu() {
	if (!element_menu || !element_nav) {
		return;
	}

	element_menu.setAttribute("aria-expanded", "false");
	element_nav.classList.remove("is-open");
}

elements_reaction.forEach((element_button) => {
	element_button.addEventListener("click", () => {
		setReaction(element_button.dataset.reactionOption);
	});
	element_button.addEventListener("pointerenter", () => {
		setReaction(element_button.dataset.reactionOption);
	});
	element_button.addEventListener("focus", () => {
		setReaction(element_button.dataset.reactionOption);
	});
});

element_flick?.addEventListener("click", flickCrown);
element_demo?.addEventListener("pointermove", updateEyes);
element_demo?.addEventListener("pointerleave", resetEyes);
element_menu?.addEventListener("click", toggleMenu);

element_nav?.querySelectorAll("a").forEach((element_link) => {
	element_link.addEventListener("click", closeMenu);
});

window.addEventListener("resize", () => {
	if (window.innerWidth > 760) {
		closeMenu();
	}
});
