(() => {
  const $ = id => document.getElementById(id);
  const clamp = n => Math.max(0, Math.min(100, n));

  const defaults = {
    hunger: 82,
    mood: 86,
    curiosity: 58,
    day: 1,
    log: "Бульба рад тебя видеть!",
    last: Date.now(),
    lastInteraction: Date.now(),
    events: 0,
    affection: 10,
    personality: "curious",
    state: "idle",
    ownerVisits: 1
  };

  let state;

  try {
    state = {
      ...defaults,
      ...JSON.parse(localStorage.getItem("bulba-save") || "{}")
    };
  } catch {
    state = { ...defaults };
  }

  const save = () => {
    localStorage.setItem("bulba-save", JSON.stringify(state));
  };

  function say(text, caption = text) {
    $("speech").textContent = text;
    $("scene-caption").textContent = caption;
    $("journal").textContent = text;
    state.log = text;
    save();
  }

  function behavior(name) {
    const pet = $("bulba");

    pet.classList.remove(
      "idle", "happy", "hungry", "sleepy",
      "sleeping", "sad", "curious", "eating"
    );

    pet.classList.add(name);
    state.state = name;
    save();
  }

  function render() {
    ["hunger", "mood", "curiosity"].forEach(key => {
      $(key + "-val").textContent =
        Math.round(state[key]) + "%";

      $(key + "-bar").style.width = state[key] + "%";
    });

    $("day").textContent = "День " + state.day;

    $("journal").textContent = state.log;

    const affectionElement = $("last-seen");

    if (affectionElement) {
      affectionElement.textContent =
        "Привязанность: " + Math.round(state.affection) + "%";
    }
  }

  function updateOffline() {
    const now = Date.now();
    const elapsed = Math.max(0, now - state.last);
    const hours = elapsed / 3600000;

    state.hunger = clamp(state.hunger - hours * 2);
    state.mood = clamp(state.mood - hours * 1.2);
    state.curiosity = clamp(state.curiosity + hours * 0.5);

    const previousDay = Math.floor(state.last / 86400000);
    const currentDay = Math.floor(now / 86400000);

    state.day += Math.max(0, currentDay - previousDay);
    state.last = now;
  }

  function welcomeOwner() {
    const away = Date.now() - state.lastInteraction;
    const hours = away / 3600000;

    state.ownerVisits++;

    if (hours > 12) {
      state.affection = clamp(state.affection + 2);
      behavior("happy");
      say("Ты вернулся! Бульба очень скучал! 🥔");
    } else if (hours > 3) {
      behavior("happy");
      say("Ура! Ты снова здесь!");
    } else {
      behavior("idle");
      say("Привет! Рад тебя видеть!");
    }

    state.lastInteraction = Date.now();
    save();
  }

  function personalityBehavior() {
    const personalities = {
      curious: {
        state: "curious",
        text: "Бульба что-то внимательно изучает."
      },
      lazy: {
        state: "sleepy",
        text: "Бульба лениво потягивается..."
      },
      cheerful: {
        state: "happy",
        text: "Бульба сегодня особенно веселый!"
      },
      shy: {
        state: "idle",
        text: "Бульба застенчиво выглядывает."
      }
    };

    return personalities[state.personality] || personalities.curious;
  }

  let actionUntil = 0;

  function live() {
    if (Date.now() < actionUntil) return;

    const hour = new Date().getHours();

    if (hour >= 23 || hour < 7) {
      behavior("sleeping");
      $("scene-caption").textContent = "Бульба сладко спит 💤";
      return;
    }

    if (state.hunger < 20) {
      behavior("hungry");
      say("Бульба проголодался. Может, покормишь?");
      return;
    }

    if (state.mood < 25) {
      behavior("sad");
      say("Бульба грустит. Ему не хватает внимания.");
      return;
    }

    if (state.mood < 45) {
      behavior("sleepy");
      $("scene-caption").textContent = "Бульба немного устал.";
      return;
    }

    const next = personalityBehavior();

    behavior(next.state);
    $("scene-caption").textContent = next.text;
  }

  function interact() {
    state.lastInteraction = Date.now();
    state.affection = clamp(state.affection + 1);
    save();
  }

  $("pet-btn").addEventListener("click", () => {
    interact();

    state.mood = clamp(state.mood + 9);

    behavior("happy");

    say([
      "Бульба довольно жмурится. Мр-р-р!",
      "Бульба прижался к твоей руке!",
      "Бульба подпрыгнул от радости!",
      "Кажется, Бульба тебя очень любит!"
    ][Math.floor(Math.random() * 4)]);

    actionUntil = Date.now() + 10000;
    render();
  });

  $("food-btn").addEventListener("click", () => {
    interact();

    state.hunger = clamp(state.hunger + 18);
    state.mood = clamp(state.mood + 4);

    behavior("eating");

    say("Ням-ням! Бульба съел ягодку 🍓");

    actionUntil = Date.now() + 8000;
    render();
  });

  const events = [
    {
      icon: "🦋",
      text: "Бульба заметил красивую бабочку!",
      mood: 8,
      curiosity: 12
    },
    {
      icon: "💎",
      text: "Бульба нашёл настоящий кристалл!",
      mood: 10,
      curiosity: 15
    },
    {
      icon: "🐌",
      text: "К Бульбе заглянула улитка!",
      mood: 7,
      curiosity: 10
    },
    {
      icon: "🍄",
      text: "Бульба обнаружил необычный гриб!",
      mood: 5,
      curiosity: 13
    },
    {
      icon: "🪶",
      text: "Бульба поймал пёрышко!",
      mood: 9,
      curiosity: 8
    }
  ];

  let active = null;

  function explore() {
    if (active) return;

    interact();

    active = events[
      Math.floor(Math.random() * events.length)
    ];

    const item = document.createElement("button");

    item.className = "found";
    item.textContent = active.icon;

    item.style.left = (Math.random() * 65 + 15) + "%";
    item.style.top = (Math.random() * 30 + 43) + "%";

    item.addEventListener("click", () => {
      state.mood = clamp(state.mood + active.mood);
      state.curiosity = clamp(
        state.curiosity + active.curiosity
      );

      state.events++;

      say(active.text);

      active = null;
      $("objects").innerHTML = "";

      behavior("happy");
      actionUntil = Date.now() + 8000;

      render();
    });

    $("objects").append(item);

    behavior("curious");
    say("Бульба что-то нашёл! Нажми на находку.");
  }

  $("explore-btn").addEventListener("click", explore);

  function blink() {
    if (state.state === "sleeping") return;

    $("bulba").classList.add("blink");

    setTimeout(() => {
      $("bulba").classList.remove("blink");
    }, 180);
  }

  $("reset-btn").addEventListener("click", () => {
    if (!confirm("Начать жизнь Бульбы заново?")) return;

    state = {
      ...defaults,
      last: Date.now(),
      lastInteraction: Date.now()
    };

    active = null;
    $("objects").innerHTML = "";

    behavior("idle");
    say("Привет! Бульба начинает новую жизнь!");

    render();
  });

  updateOffline();
  welcomeOwner();
  render();

  setInterval(() => {
    state.hunger = clamp(state.hunger - 0.35);
    state.curiosity = clamp(state.curiosity + 0.2);

    if (state.hunger < 25) {
      state.mood = clamp(state.mood - 0.3);
    }

    state.last = Date.now();

    render();
    save();
  }, 60000);

  setInterval(live, 12000);
  setInterval(blink, 3500);

  document.addEventListener("visibilitychange", () => {
    if (!document.hidden) {
      updateOffline();
      live();
      render();
    }
  });

  if ("serviceWorker" in navigator &&
      location.protocol !== "file:") {
    navigator.serviceWorker.register("./sw.js").catch(() => {});
  }

})();
