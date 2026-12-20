// daiRH agent plugin for magpie.
//
// Generated per machine by daiRH::dairh_magpie_plugin(), which fills in the
// config path and the package directory. Registers daiRH on magpie's Agents
// page: picking one of magpie's models for daiRH makes magpie write the
// provider, the model, daiRH's own gateway key and base_url = "auto" into
// daiRH's config.json; switching daiRH back to its own model (or off) puts
// every key back as it was.
//
// "auto" tells daiRH to discover the gateway address itself (the same as an
// empty base_url), so a changed gateway port never leaves daiRH pointing
// somewhere stale. A placeholder is written rather than "" because a host is
// free to skip empty values; "auto" survives either way.
//
// dir is the package directory: magpie's docs name it (or a `bin` on PATH) as
// what says the agent is installed.
//
// Field reference: https://usemagpie.ai/docs/plugins. Runs inside magpie's
// own process (moejs): plain ES module, no imports and no Node APIs -- and
// nothing newer than the syntax the official samples use (no optional
// chaining, no nullish coalescing).

export const agent = {
  id: "dairh",
  name: "daiRH",
  dir: __DAIRH_DIR__,
  config: __DAIRH_CONFIG__,
  model: "model",
  ua: ["daiRH"],
  notice:
    "daiRH reads its config when the panel opens: reopen the panel to use the new model.",
};

export function connect({ gateway }) {
  return {
    provider: "magpie",
    base_url: "auto",
    api_key: gateway && gateway.key ? gateway.key : "magpie",
  };
}
