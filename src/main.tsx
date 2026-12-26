import { StrictMode, Suspense, lazy, type ReactNode } from "react";
import { createRoot } from "react-dom/client";
import { BrowserRouter, Navigate, Route, Routes, useLocation } from "react-router-dom";
import { MotionConfig } from "framer-motion";
import "./index.css";
import { configured } from "./lib/supabase";
import { AppProvider, ToastProvider, useApp } from "./lib/state";
import { Layout } from "./components/Layout";
import { Empty, LinkButton, Loading } from "./components/ui";
import { Home, HowItWorks } from "./pages/Home";
import { Library, ScriptPage } from "./pages/Scripts";
import { Forgot, Login, Register, Reset } from "./pages/Auth";
import { KeyPage } from "./pages/Key";
import { Executors } from "./pages/Executors";
import { Requests } from "./pages/Requests";
import { Community } from "./pages/Community";
import { Shop } from "./pages/Shop";

const Account = lazy(() => import("./pages/account/Account"));
const Admin = lazy(() => import("./pages/admin/Admin"));

function SignedIn({ staff, children }: { staff?: boolean; children: ReactNode }) {
  const { ready, session, profile } = useApp();
  const { pathname } = useLocation();
  if (!ready) return <Loading />;
  if (!session) return <Navigate to={`/login?next=${encodeURIComponent(pathname)}`} replace />;
  if (!profile) return <Empty title="Your profile did not load">Refresh the page. If this stays, sign out and back in.</Empty>;
  if (staff && profile.role !== "admin" && profile.role !== "moderator") return <NotFound />;
  return <>{children}</>;
}
const NotFound = () => (
  <Empty title="This page does not exist"><LinkButton to="/scripts" kind="ghost" small className="mt-4">Browse scripts</LinkButton></Empty>
);

const Setup = () => (
  <main className="mx-auto max-w-xl px-5 py-24">
    <h1 className="text-3xl font-bold">Connect Supabase</h1>
    <p className="mt-4 text-mute">Copy <code>.env.example</code> to <code>.env</code>, fill in <code>VITE_SUPABASE_URL</code> and <code>VITE_SUPABASE_ANON_KEY</code>, then start the site again. The README has the full steps.</p>
  </main>
);

const App = () => (
  <BrowserRouter>
    <MotionConfig reducedMotion="user">
      <ToastProvider>
        <AppProvider>
          <Suspense fallback={<Loading />}>
            <Routes>
              <Route element={<Layout />}>
                <Route index element={<Home />} />
                <Route path="scripts" element={<Library />} />
                <Route path="scripts/:slug" element={<ScriptPage />} />
                <Route path="how-it-works" element={<HowItWorks />} />
                <Route path="executors" element={<Executors />} />
                <Route path="community" element={<Community />} />
                <Route path="requests" element={<Requests />} />
                <Route path="shop" element={<Shop />} />
                <Route path="key" element={<KeyPage />} />
                <Route path="login" element={<Login />} />
                <Route path="register" element={<Register />} />
                <Route path="forgot" element={<Forgot />} />
                <Route path="reset" element={<Reset />} />
                <Route path="account/:tab?" element={<SignedIn><Account /></SignedIn>} />
                <Route path="admin/:tab?" element={<SignedIn staff><Admin /></SignedIn>} />
                <Route path="*" element={<NotFound />} />
              </Route>
            </Routes>
          </Suspense>
        </AppProvider>
      </ToastProvider>
    </MotionConfig>
  </BrowserRouter>
);

createRoot(document.getElementById("root")!).render(<StrictMode>{configured ? <App /> : <Setup />}</StrictMode>);
