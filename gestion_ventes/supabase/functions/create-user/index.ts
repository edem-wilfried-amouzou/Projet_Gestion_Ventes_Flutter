import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

const ROLES_AUTORISES = new Set([
  "gerant",
  "vendeur",
  "livreur",
]);

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const supabaseServiceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !supabaseAnonKey || !supabaseServiceRoleKey) {
      return new Response(
        JSON.stringify({ error: "Configuration serveur Supabase incomplète." }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const authHeader = req.headers.get("Authorization");
    if (!authHeader) {
      return new Response(
        JSON.stringify({ error: "En-tête Authorization manquant." }),
        { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    // Vérifier l'identité et le rôle de l'appelant via son JWT
    const callerClient = createClient(supabaseUrl, supabaseAnonKey, {
      global: { headers: { Authorization: authHeader } },
    });

    const {
      data: { user: caller },
      error: callerError,
    } = await callerClient.auth.getUser();

    if (callerError || !caller) {
      return new Response(
        JSON.stringify({ error: "Session appelant invalide." }),
        { status: 401, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const adminClient = createClient(supabaseUrl, supabaseServiceRoleKey);

    const { data: callerProfile, error: profileError } = await adminClient
      .from("profiles")
      .select("role, actif")
      .eq("id", caller.id)
      .maybeSingle();

    if (
      profileError ||
      !callerProfile ||
      callerProfile.actif !== true ||
      callerProfile.role !== "administrateur"
    ) {
      return new Response(
        JSON.stringify({
          error: "Accès refusé : seul un administrateur actif peut créer un compte.",
        }),
        { status: 403, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const body = await req.json();
    const email = typeof body.email === "string" ? body.email.trim() : "";
    const password = typeof body.password === "string" ? body.password : "";
    const nom = typeof body.nom === "string" ? body.nom.trim() : "";
    const telephone =
      typeof body.telephone === "string" ? body.telephone.trim() : null;
    const role = typeof body.role === "string" ? body.role.trim() : "";
    const actif = typeof body.actif === "boolean" ? body.actif : true;

    if (!email || !email.includes("@")) {
      return new Response(
        JSON.stringify({ error: "Adresse e-mail invalide." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }
    if (password.length < 6) {
      return new Response(
        JSON.stringify({
          error: "Le mot de passe doit contenir au moins 6 caractères.",
        }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }
    if (!nom) {
      return new Response(
        JSON.stringify({ error: "Le nom est obligatoire." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }
    if (!ROLES_AUTORISES.has(role)) {
      return new Response(
        JSON.stringify({ error: "Rôle utilisateur invalide." }),
        { status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const { data: created, error: createError } =
      await adminClient.auth.admin.createUser({
        email,
        password,
        email_confirm: true,
        user_metadata: { nom, role },
      });

    if (createError || !created.user) {
      const msg = createError?.message ?? "Impossible de créer le compte.";
      const status = msg.toLowerCase().includes("already") ? 409 : 400;
      return new Response(
        JSON.stringify({ error: msg }),
        { status, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    const { error: upsertError } = await adminClient.from("profiles").upsert({
      id: created.user.id,
      nom,
      telephone: telephone && telephone.length > 0 ? telephone : null,
      role,
      actif,
    });

    if (upsertError) {
      await adminClient.auth.admin.deleteUser(created.user.id);
      return new Response(
        JSON.stringify({ error: "Erreur lors de la création du profil." }),
        { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
      );
    }

    return new Response(
      JSON.stringify({
        user: {
          id: created.user.id,
          nom,
          telephone,
          role,
          actif,
        },
      }),
      { status: 201, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  } catch (err) {
    return new Response(
      JSON.stringify({ error: String(err) }),
      { status: 500, headers: { ...corsHeaders, "Content-Type": "application/json" } },
    );
  }
});
