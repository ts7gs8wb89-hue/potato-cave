(() => {
  "use strict";

  const config = window.POTATO_CAVE_CONFIG || {};
  let client = null;
  let userId = null;
  let ready = false;
  let timer = null;
  let queuedState = null;

  function status(message) {
    const node = document.getElementById("cloud-status");
    if (node) node.textContent = message;
  }

  function configured() {
    return Boolean(
      config.url &&
      config.anonKey &&
      !config.anonKey.includes("ВСТАВЬ")
    );
  }

  async function init(localState) {
    if (!configured() || !window.supabase) {
      status("☁️ Облако: ожидает настройки");
      return { state: null };
    }

    try {
      client = window.supabase.createClient(config.url, config.anonKey);
      let sessionResult = await client.auth.getSession();
      let session = sessionResult.data && sessionResult.data.session;

      if (!session) {
        const authResult = await client.auth.signInAnonymously();
        if (authResult.error) throw authResult.error;
        session = authResult.data.session;
      }

      if (!session || !session.user) throw new Error("Не удалось создать облачный профиль");
      userId = session.user.id;

      const result = await client
        .from("pet_saves")
        .select("state, updated_at")
        .eq("user_id", userId)
        .maybeSingle();

      if (result.error) throw result.error;

      ready = true;
      status("☁️ Облако подключено");

      const remoteState = result.data && result.data.state;
      if (remoteState && Number(remoteState.last || 0) > Number(localState.last || 0)) {
        return { state: remoteState };
      }

      await push(localState);
      return { state: null };
    } catch (error) {
      ready = false;
      status("☁️ Нет связи с облаком");
      console.error("Potato Cave cloud:", error);
      return { state: null };
    }
  }

  async function push(state) {
    if (!ready || !client || !userId || !state) return;
    const result = await client.from("pet_saves").upsert({
      user_id: userId,
      state,
      updated_at: new Date().toISOString()
    }, { onConflict: "user_id" });

    if (result.error) {
      status("☁️ Ошибка синхронизации");
      console.error("Potato Cave sync:", result.error);
      return;
    }
    status("☁️ Сохранено в облако");
  }

  function queue(state) {
    if (!ready) return;
    queuedState = JSON.parse(JSON.stringify(state));
    clearTimeout(timer);
    timer = setTimeout(() => {
      const next = queuedState;
      queuedState = null;
      push(next);
    }, 900);
  }

  window.BulbaCloud = { init, queue, status };
})();
