(() => {
  "use strict";

  const $ = id => document.getElementById(id);
  const clamp = value => Math.max(0, Math.min(100, value));
  const SAVE_KEY = "bulba-save-v2";
  const OLD_SAVE_KEY = "bulba-save";

  const defaults = {
    hunger: 82, mood: 86, curiosity: 58, day: 1,
    log: "Бульба рад тебя видеть!", last: Date.now(),
    lastInteraction: Date.now(), affection: 10, events: 0,
    personality: "curious", state: "idle", totalVisits: 1,
    bornAt: Date.now(), lastDailyDay: new Date().toDateString(), giftClaimedOn: null, collection: []
  };

  function loadState() {
    try {
      const saved = localStorage.getItem(SAVE_KEY) || localStorage.getItem(OLD_SAVE_KEY);
      return { ...defaults, ...(saved ? JSON.parse(saved) : {}) };
    } catch { return { ...defaults }; }
  }

  let state = loadState();
  let actionUntil = 0;
  let activeFind = null;

  const save = () => {
    state.last = Date.now();
    localStorage.setItem(SAVE_KEY, JSON.stringify(state));
    if (window.BulbaCloud) window.BulbaCloud.queue(state);
  };

  function setSpeech(text, caption = text) {
    $("speech").textContent = text;
    $("scene-caption").textContent = caption;
    state.log = text;
    save();
    render();
  }

  function setBehavior(name) {
    const pet = $("bulba");
    pet.classList.remove("idle","happy","hungry","sleepy","sleeping","sad","curious","eating");
    pet.classList.add(name);
    state.state = name;
  }

  function render() {
    ["hunger","mood","curiosity"].forEach(key => {
      const value = Math.round(state[key]);
      $(key + "-val").textContent = value + "%";
      $(key + "-bar").style.width = value + "%";
    });
    $("day").textContent = "День " + state.day;
    $("journal").textContent = state.log;
    const lastSeen = $("last-seen");
    if (lastSeen) lastSeen.textContent = "Привязанность: " + Math.round(state.affection) + "%";
    renderCollection();
    renderAchievements();
    const giftButton = $("gift-btn");
    if (giftButton) {
      const claimed = state.giftClaimedOn === new Date().toDateString();
      giftButton.disabled = claimed;
      giftButton.textContent = claimed ? "✓ Подарок получен" : "🎁 Подарок дня";
    }
  }

  function renderAchievements() {
    const box = $("achievement-list");
    const count = $("achievement-count");
    if (!box || !count) return;
    const unique = Array.isArray(state.collection) ? state.collection.length : 0;
    const achievements = [
      {icon:"🔍",name:"Первое открытие",desc:"Найти первый предмет",done:state.events >= 1},
      {icon:"🧭",name:"Любопытный нос",desc:"Исследовать пещеру 5 раз",done:state.events >= 5},
      {icon:"🎒",name:"Собиратель",desc:"Собрать 5 разных предметов",done:unique >= 5},
      {icon:"🤍",name:"Лучшие друзья",desc:"Достичь 50% привязанности",done:state.affection >= 50}
    ];
    const unlocked = achievements.filter(item => item.done).length;
    count.textContent = unlocked + " / " + achievements.length;
    box.replaceChildren(...achievements.map(item => {
      const card = document.createElement("div");
      card.className = "achievement" + (item.done ? " unlocked" : "");
      const icon = document.createElement("span");
      icon.className = "achievement-icon";
      icon.textContent = item.done ? item.icon : "🔒";
      const copy = document.createElement("span");
      copy.className = "achievement-copy";
      const title = document.createElement("b");
      title.textContent = item.name;
      const desc = document.createElement("small");
      desc.textContent = item.desc;
      copy.append(title,desc);
      card.append(icon,copy);
      return card;
    }));
  }

  function applyElapsedTime() {
    const now = Date.now();
    const elapsedHours = Math.max(0, now - (state.last || now)) / 3600000;
    state.hunger = clamp(state.hunger - elapsedHours * 2.2);
    state.mood = clamp(state.mood - elapsedHours * (state.hunger < 25 ? 2 : 1.1));
    state.curiosity = clamp(state.curiosity + elapsedHours * 0.7);
    const today = new Date().toDateString();
    if (state.lastDailyDay !== today) {
      state.day += 1;
      state.lastDailyDay = today;
    }
    state.last = now;
    save();
  }

  function greet() {
    const awayHours = Math.max(0, Date.now() - state.lastInteraction) / 3600000;
    state.totalVisits = (state.totalVisits || 0) + 1;
    if (awayHours >= 12) {
      setBehavior("happy");
      setSpeech("Ты вернулся! Бульба очень скучал! 🥔");
      state.affection = clamp(state.affection + 3);
    } else if (awayHours >= 3) {
      setBehavior("happy");
      setSpeech("Ура, ты снова здесь! Бульба рад тебя видеть!");
    } else {
      setBehavior("idle");
      setSpeech("Привет! Я Бульба. Хорошо, что ты рядом 🤍");
    }
    state.lastInteraction = Date.now();
    save();
  }

  function registerInteraction() {
    state.lastInteraction = Date.now();
    state.affection = clamp(state.affection + 1);
    save();
  }

  function showNeeds() {
    if (state.hunger <= 12) {
      setBehavior("hungry");
      setSpeech("Бульба совсем проголодался... Пожалуйста, покорми его 🥺");
      return true;
    }
    if (state.mood <= 18) {
      setBehavior("sad");
      setSpeech("Бульба загрустил. Ему очень не хватает твоего внимания.");
      return true;
    }
    if (state.hunger <= 28) {
      setBehavior("hungry");
      $("scene-caption").textContent = "У Бульбы урчит животик...";
      return true;
    }
    if (state.mood <= 35) {
      setBehavior("sad");
      $("scene-caption").textContent = "Бульбе немного одиноко.";
      return true;
    }
    return false;
  }

  const ambientActions = [
    {state:"curious",text:"Бульба разглядывает мерцающий кристалл ✨",caption:"Что там блестит?"},
    {state:"happy",text:"Бульба тихонько подпрыгивает от радости!",caption:"У Бульбы хорошее настроение"},
    {state:"idle",text:"Бульба уютно устроился и осматривает пещеру.",caption:"В пещере спокойно и уютно"},
    {state:"curious",text:"Бульба заметил что-то шевелящееся у стены...",caption:"Кажется, там кто-то есть"},
    {state:"sleepy",text:"Бульба сладко зевнул и потёр глазки.",caption:"Кажется, пора отдохнуть"},
    {state:"happy",text:"Бульба машет тебе маленькой лапкой!",caption:"Привет от Бульбы 👋"},
    {state:"curious",text:"Бульба изучает необычный камешек.",caption:"Маленький исследователь"},
    {state:"idle",text:"Бульба прислушивается к звукам пещеры.",caption:"Кап-кап... Где-то капает вода"}
  ];

  function autonomousLife() {
    if (Date.now() < actionUntil) return;
    const hour = new Date().getHours();
    if (hour >= 23 || hour < 7) {
      setBehavior("sleeping");
      $("scene-caption").textContent = "Бульба сладко спит. Тс-с-с... 💤";
      return;
    }
    if (showNeeds()) return;
    const action = ambientActions[Math.floor(Math.random() * ambientActions.length)];
    setBehavior(action.state);
    $("scene-caption").textContent = action.caption;
    if (Math.random() < 0.32) {
      $("speech").textContent = action.text;
      state.log = action.text;
    }
    if (action.state === "happy") state.mood = clamp(state.mood + 1);
    if (action.state === "curious") state.curiosity = clamp(state.curiosity + 1);
    save();
    render();
  }

  $("pet-btn").addEventListener("click", () => {
    registerInteraction();
    state.mood = clamp(state.mood + 10);
    state.affection = clamp(state.affection + 2);
    setBehavior("happy");
    const phrases = [
      "Бульба довольно жмурится. Мр-р-р!",
      "Бульба прижался к твоей руке. Ему приятно 🤍",
      "Бульба подпрыгнул от радости!",
      "Кажется, Бульба тебя очень любит!",
      "Бульба смешно зажмурился от ласки."
    ];
    setSpeech(phrases[Math.floor(Math.random() * phrases.length)]);
    actionUntil = Date.now() + 10000;
  });

  $("food-btn").addEventListener("click", () => {
    registerInteraction();
    if (state.hunger >= 97) {
      setBehavior("happy");
      setSpeech("Бульба уже сыт! Но спасибо за заботу 💚");
    } else {
      state.hunger = clamp(state.hunger + 22);
      state.mood = clamp(state.mood + 5);
      setBehavior("eating");
      setSpeech("Ням-ням! Бульба с удовольствием съел ягодку 🍓");
    }
    actionUntil = Date.now() + 9000;
    render();
    save();
  });

  function addToCollection(entry) {
    if (!Array.isArray(state.collection)) state.collection = [];
    const exists = state.collection.some(item =>
      item && item.name === entry.name
    );
    if (!exists) {
      state.collection.push({ icon: entry.icon, name: entry.name });
    }
    renderCollection();
    save();
  }

  function renderCollection() {
    const container = $("collection-items");
    const count = $("collection-count");
    if (!container || !count) return;
    const items = Array.isArray(state.collection) ? state.collection : [];
    count.textContent = items.length + (items.length === 1 ? " находка" : items.length >= 2 && items.length <= 4 ? " находки" : " находок");
    if (!items.length) {
      container.innerHTML = '<span class="collection-empty">Пока пусто. Отправляйтесь исследовать пещеру!</span>';
      return;
    }
    container.replaceChildren(...items.map(entry => {
      const chip = document.createElement("span");
      chip.className = "collection-item";
      chip.textContent = entry.icon + " " + entry.name + (entry.rarity ? " · " + entry.rarity : "");
      chip.title = entry.rarity ? entry.rarity + " находка" : entry.name;
      if (entry.rarity) chip.classList.add("collection-rare");
      return chip;
    }));
  }

  const discoveries = [
    {icon:"🦋",name:"Бабочка",text:"Бульба познакомился с красивой бабочкой!",mood:9,curiosity:13},
    {icon:"💎",name:"Кристалл",text:"Бульба нашёл сверкающий кристалл!",mood:11,curiosity:16},
    {icon:"🐌",name:"Улитка",text:"К Бульбе в гости заползла улитка!",mood:8,curiosity:12},
    {icon:"🍄",name:"Светящийся гриб",text:"Бульба обнаружил необычный светящийся гриб!",mood:7,curiosity:15},
    {icon:"🪶",name:"Пёрышко",text:"Бульба нашёл красивое пёрышко!",mood:9,curiosity:10},
    {icon:"✨",name:"Волшебная искра",text:"Бульба заметил маленькую волшебную искру!",mood:12,curiosity:12}
  ];

  const rareDiscoveries = [
    {icon:"🪷",name:"Лунный цветок",rarity:"Редкая",text:"Невероятно! Бульба нашёл лунный цветок, который распускается только в темноте!",mood:22,curiosity:25},
    {icon:"🦄",name:"Крошечный рог единорога",rarity:"Очень редкая",text:"Это настоящее чудо! Среди камней спрятался крошечный рог единорога!",mood:28,curiosity:30},
    {icon:"👑",name:"Корона древнего короля",rarity:"Легендарная",text:"Легендарная находка! Бульба откопал корону древнего короля пещеры!",mood:35,curiosity:35}
  ];

  const caveEvents = [
    {text:"В глубине пещеры раздался тихий звон… Может, там спрятано сокровище? 🔔",mood:4},
    {text:"Мимо пролетела стая светлячков и осветила всю пещеру! ✨",mood:7},
    {text:"С потолка упала капелька волшебной росы. Бульба загадал желание 💧",mood:5},
    {text:"Из-за камня выглянул любопытный мышонок и тут же убежал! 🐭",mood:6}
  ];

  function explore() {
    if (activeFind) return;
    registerInteraction();
    const roll = Math.random();
    if (roll < 0.06) {
      activeFind = rareDiscoveries[2];
    } else if (roll < 0.18) {
      activeFind = rareDiscoveries[1];
    } else if (roll < 0.34) {
      activeFind = rareDiscoveries[0];
    } else {
      activeFind = discoveries[Math.floor(Math.random() * discoveries.length)];
    }
    const item = document.createElement("button");
    item.className = "found";
    item.type = "button";
    item.textContent = activeFind.icon;
    item.setAttribute("aria-label","Подобрать находку");
    item.style.left = (Math.random() * 62 + 18) + "%";
    item.style.top = (Math.random() * 27 + 43) + "%";
    item.addEventListener("click", () => {
      if (!activeFind) return;
      state.mood = clamp(state.mood + activeFind.mood);
      state.curiosity = clamp(state.curiosity + activeFind.curiosity);
      state.events += 1;
      addToCollection(activeFind);
      state.affection = clamp(state.affection + 1);
      const message = activeFind.text;
      activeFind = null;
      $("objects").replaceChildren();
      setBehavior("happy");
      setSpeech(message);
      actionUntil = Date.now() + 9000;
      save();
      render();
    });
    $("objects").replaceChildren(item);
    setBehavior("curious");
    const isRare = Boolean(activeFind.rarity);
    setSpeech(isRare
      ? "✨ " + activeFind.rarity + " находка! Нажми на неё, чтобы забрать!"
      : "Бульба что-то нашёл! Нажми на находку, чтобы посмотреть.");
    if (!isRare && Math.random() < 0.28) {
      const event = caveEvents[Math.floor(Math.random() * caveEvents.length)];
      state.mood = clamp(state.mood + event.mood);
      $("scene-caption").textContent = event.text;
      save();
      render();
    }
  }

  $("explore-btn").addEventListener("click", explore);

  $("gift-btn").addEventListener("click", () => {
    const today = new Date().toDateString();
    if (state.giftClaimedOn === today) return;
    registerInteraction();
    const gifts = [
      {icon:"🍓",name:"корзинку сладких ягод",hunger:24,mood:5,curiosity:0},
      {icon:"💎",name:"маленький сияющий кристалл",hunger:0,mood:14,curiosity:20},
      {icon:"🍯",name:"баночку лесного мёда",hunger:18,mood:12,curiosity:0},
      {icon:"🌸",name:"душистый цветок",hunger:0,mood:20,curiosity:10},
      {icon:"⭐",name:"волшебную звёздочку",hunger:5,mood:16,curiosity:16}
    ];
    const gift = gifts[Math.floor(Math.random() * gifts.length)];
    state.hunger = clamp(state.hunger + gift.hunger);
    state.mood = clamp(state.mood + gift.mood);
    state.curiosity = clamp(state.curiosity + gift.curiosity);
    state.affection = clamp(state.affection + 2);
    state.giftClaimedOn = today;
    addToCollection({
      icon: gift.icon,
      name: gift.name.charAt(0).toUpperCase() + gift.name.slice(1)
    });
    setBehavior("happy");
    setSpeech("Сегодня Бульбе достался подарок: " + gift.name + " " + gift.icon + " Спасибо за сюрприз!");
    actionUntil = Date.now() + 10000;
    save();
    render();
  });

  function blink() {
    if (state.state === "sleeping") return;
    $("bulba").classList.add("blink");
    setTimeout(() => $("bulba").classList.remove("blink"), 180);
  }

  $("reset-btn").addEventListener("click", () => {
    if (!confirm("Начать жизнь Бульбы заново? Это удалит его текущий прогресс.")) return;
    state = {...defaults,last:Date.now(),lastInteraction:Date.now(),bornAt:Date.now()};
    activeFind = null;
    actionUntil = 0;
    $("objects").replaceChildren();
    setBehavior("idle");
    setSpeech("Привет! Бульба начинает новую жизнь. Будем дружить? 🥔");
    save();
    render();
  });

  // Не трогаем локальное сохранение до ответа облака: иначе свежая метка
  // времени маскирует более новую облачную копию после перезагрузки.
  render();
  const boot = window.BulbaCloud
    ? window.BulbaCloud.init(state)
    : Promise.resolve({state:null});

  boot.then(result => {
    if (result && result.state) {
      state = {...defaults,...result.state};
      localStorage.setItem(SAVE_KEY,JSON.stringify(state));
      setBehavior(state.state || "idle");
      $("speech").textContent = state.log || "Бульба вернулся из облака 🤍";
    }
    applyElapsedTime();
    greet();
    render();
  }).catch(error => {
    console.error("Bulba startup:",error);
    applyElapsedTime();
    greet();
    render();
  });

  setInterval(() => {
    state.hunger = clamp(state.hunger - 0.12);
    state.curiosity = clamp(state.curiosity + 0.08);
    if (state.hunger < 30) state.mood = clamp(state.mood - 0.08);
    if (state.hunger > 70 && state.mood < 90) state.mood = clamp(state.mood + 0.025);
    save();
    render();
  },60000);

  setInterval(autonomousLife,12000);
  setInterval(blink,3500);

  document.addEventListener("visibilitychange",() => {
    if (!document.hidden) {
      applyElapsedTime();
      autonomousLife();
      render();
    }
  });
  window.addEventListener("pagehide",save);

  if ("serviceWorker" in navigator && location.protocol !== "file:") {
    navigator.serviceWorker.register("./sw.js").catch(() => {});
  }
})();
