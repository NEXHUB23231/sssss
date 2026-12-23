import { createClient } from "@supabase/supabase-js";

const url = (import.meta.env.VITE_SUPABASE_URL ?? "").replace(/\/$/, "");
const anon = import.meta.env.VITE_SUPABASE_ANON_KEY ?? "";

export const configured = Boolean(url && anon);
export const supabase = createClient(url || "http://localhost", anon || "missing");
export const API = `${url}/functions/v1/api`;
export const loaderCode = (slug?: string) =>
  `loadstring(game:HttpGet("${API}/loader${slug ? `?s=${slug}` : ""}"))()`;

/** Unwraps a Supabase answer: returns the data or throws a readable error. */
export async function run<T>(query: PromiseLike<{ data: T | null; error: { message: string } | null }>): Promise<T> {
  const { data, error } = await query;
  if (error) throw new Error(error.message);
  return data as T;
}
export const rpc = <T = unknown>(name: string, args?: Record<string, unknown>) =>
  run<T>(supabase.rpc(name, args) as never);
