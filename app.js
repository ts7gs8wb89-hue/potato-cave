(() => {
  const $ = id => document.getElementById(id);

  const defaults = {
    hunger: 82,
    mood: 86,
    curiosity: 58,
    energy: 90,
    day: 1,
    log: "Сегодня Бульба обустроился в своей пещере.",
    last: Date.now(),
    events: 0,
    state: "idle",
    personality: "curious"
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

  const clamp = n => Math.max(0, Math.min(100, n));

  let active = null;
  let actionUntil = 0;
  let lastBehavior = Date.now();

  function save() {
    localStorage.setItem("bulba-save", JSON.stringify(state));
  }

  function say(text, caption = text) {
    $("speech").textContent = text;
    $("scene-caption").textContent = caption;
    state.log = text;
    $("journal").textContent = text;
    save();
  }

  function setBehavior(behavior) {
    const pet = $("bulba");

    pet.classList.remove(
      "idle", "happy", "hungry", "sleepy",
      "sleeping", "sad", "curious", "eating"
    );

    pet.classList.add(behavior);
    state.state = behavior;
    save();
  }

  function render() {
    for (const key of ["hunger", "mood", "curiosity"]) {
      $(key + "-val").textContent =
        Math.round(state[key]) + "%";

      $(key + "-bar").style.width =
        state[key] + "%";
    }

    $("day").textContent = "День " + state.day;
  }

  function sleep() {
    setBehavior("sleeping");
    say("Хр-р-р... Бульба сладко спит. 💤");
  }

  function wakeUp() {
    setBehavior("happy");
    state.energy = clamp(state.energy + 20);
    say("Доброе утро! Бульба проснулся! ☀️");
    actionUntil = Date.now() + 10000;
  }

  function autonomousBehavior() {
    const now = new Date();
    const hour = now.getHours();

    if (Date.now() < actionUntil) return;

    if (hour >= 23 || hour < 7) {
      if (state.energy < 75 || state.state !== "sleeping") {
        sleep();
      }
      return;
    }

    if (state.state === "sleeping") {
      wakeUp();
      return;
    }

    if (state.hunger < 20) {
      setBehavior("hungry");
      say("Кажется, Бульба проголодался... 🍓");
      return;
    }

    if (state.energy < 20) {
      setBehavior("sleepy");
      say("Бульба зевает. Кажется, пора отдохнуть.");
      return;
    }

    if (state.mood < 25) {
      setBehavior("sad");
      say("Бульба немного грустит. Погладь его.");
      return;
    }

    const behaviors = [
      {
        state: "idle",
        text: "Бульба спокойно отдыхает."
      },
      {
        state: "curious",
        text: "Бульба осматривается. Что там интересного?"
      },
      {
        state: "happy",
        text: "Бульба довольно подпрыгивает!"
      },
      {
        state: "idle",
        text: "Бульба задумался о чём-то своём."
      }
    ];

    const next = behaviors[
      Math.floor(Math.random() * behaviors.length)
    ];

    setBehavior(next.state);
    $("scene-caption").textContent = next.text;
  }

  function updateTime() {
    const now = Date.now();
    const elapsed = Math.max(0, now - state.last);
    const hours = elapsed / 3600000;

    state.hunger = clamp(state.hunger - hours * 2);
    state.mood = clamp(state.mood - hours * 0.8);
    state.curiosity = clamp(state.curiosity + hours * 0.5);

    state.energy = clamp(
      state.energy + hours * (state.state === "sleeping" ? 8 : -1)
    );

    const previousDay = Math.floor(state.last / 86400000);
    const currentDay = Math.floor(now / 86400000);

    state.day += Math.max(0, currentDay - previousDay);

    state.last = now;
    save();
  }

  const events = [
    {
      icon: "🦋",
      name: "бабочка",
      text: "Бульба заметил бабочку и осторожно потянулся за ней.",
      mood: 8,
      curiosity: 12
    },
    {
      icon: "💎",
      name: "кристалл",
      text: "Бульба нашёл маленький кристалл. Настоящее сокровище!",
      mood: 10,
      curiosity: 15
    },
    {
      icon: "🐌",
      name: "улитка",
      text: "В гости приползла улитка. Бульба обрёл нового знакомого.",
      mood: 7,
      curiosity: 10
    },
    {
      icon: "🍄",
      name: "гриб",
      text: "Бульба обнаружил необычный гриб.",
      mood: 5,
      curiosity: 13
    },
    {
      icon: "🪶",
      name: "пёрышко",
      text: "Бульба попытался поймать пёрышко и смешно завалился на бок.",
      mood: 9,
      curiosity: 8
    }
  ];

  function explore() {
    if (active) return;

    active = events[
      Math.floor(Math.random() * events.length)
    ];

    const el = document.createElement("button");

    el.className = "found";
    el.textContent = active.icon;

    el.style.left = (Math.random() * 65 + 15) + "%";
    el.style.top = (Math.random() * 30 + 43) + "%";

    el.addEventListener("click", () => {
      const event = active;
      active = null;

      $("objects").innerHTML = "";

      state.mood = clamp(state.mood + event.mood);
      state.curiosity = clamp(
        state.curiosity + event.curiosity
      );

      state.events++;

      setBehavior("happy");
      say(event.text, "Бульба нашёл: " + event.name);

      actionUntil = Date.now() + 8000;
      render();
    });

    $("objects").append(el);

    setBehavior("curious");
    say("Ой! Что-то появилось! Нажми на находку.");
  }

  $("pet-btn").addEventListener("click", () => {
    state.mood = clamp(state.mood + 9);

    setBehavior("happy");

    say([
      "Бульба довольно жмурится. Мр-р-р!",
      "Бульба прижался к твоей руке.",
      "Бульба подпрыгнул от радости!"
    ][Math.floor(Math.random() * 3)]);

    actionUntil = Date.now() + 10000;
    render();
  });

  $("food-btn").addEventListener("click", () => {
    state.hunger = clamp(state.hunger + 18);
    state.mood = clamp(state.mood + 4);
    state.energy = clamp(state.energy + 3);

    setBehavior("eating");

    say("Ням-ням! Бульба съел ягодку. 🍓");

    actionUntil = Date.now() + 8000;
    render();
  });

  $("explore-btn").addEventListener("click", explore);

  $("reset-btn").addEventListener("click", () => {
    if (!confirm("Начать жизнь Бульбы заново?")) return;

    state = {
      ...defaults,
      last: Date.now()
    };

    active = null;
    $("objects").innerHTML = "";

    setBehavior("idle");
    say("Бульба начинает новую жизнь. Привет!");

    render();
  });

  // Моргание
  function blink() {
    if (state.state === "sleeping") return;

    const pet = $("bulba");
    pet.classList.add("blink");

    setTimeout(() => {
      pet.classList.remove("blink");
    }, 180);
  }

  // Первоначальная загрузка
  updateTime();
  render();

  setBehavior(state.state || "idle");

  setInterval(autonomousBehavior, 12000);

  setInterval(() => {
    updateTime();

    if (state.state !== "sleeping") {
      state.hunger = clamp(state.hunger - 0.35);
      state.energy = clamp(state.energy - 0.15);
    } else {
      state.energy = clamp(state.energy + 2);
    }

    render();
    save();
  }, 60000);

  setInterval(blink, 3500);

  // Service Worker
  if ("serviceWorker" in navigator &&
      location.protocol !== "file:") {
    navigator.serviceWorker
      .register("./sw.js")
      .catch(() => {});
  }

})();
