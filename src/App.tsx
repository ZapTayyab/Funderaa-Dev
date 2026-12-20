import React, { Suspense, lazy } from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AppProvider, useApp } from './context/AppContext';
import { AppShell } from './components/AppShell';
import { ErrorBoundary } from './components/ErrorBoundary';
import { LandingPage } from './pages/LandingPage';

const LoginPage = lazy(() =>
  import('./pages/LoginPage').then((m) => ({ default: m.LoginPage })),
);
const RegisterPage = lazy(() =>
  import('./pages/RegisterPage').then((m) => ({ default: m.RegisterPage })),
);
const InvestorDashboard = lazy(() =>
  import('./pages/InvestorDashboard').then((m) => ({ default: m.InvestorDashboard })),
);
const FounderDashboard = lazy(() =>
  import('./pages/FounderDashboard').then((m) => ({ default: m.FounderDashboard })),
);
const AdminDashboard = lazy(() =>
  import('./pages/AdminDashboard').then((m) => ({ default: m.AdminDashboard })),
);
const AdminStartupApprovalsPage = lazy(() =>
  import('./pages/AdminStartupApprovalsPage').then((m) => ({
    default: m.AdminStartupApprovalsPage,
  })),
);
const StartupsPage = lazy(() =>
  import('./pages/StartupsPage').then((m) => ({ default: m.StartupsPage })),
);
const CreateStartupPage = lazy(() =>
  import('./pages/CreateStartupPage').then((m) => ({ default: m.CreateStartupPage })),
);
const MyInvestmentsPage = lazy(() =>
  import('./pages/MyInvestmentsPage').then((m) => ({ default: m.MyInvestmentsPage })),
);
const BlockchainExplorerPage = lazy(() =>
  import('./pages/BlockchainExplorerPage').then((m) => ({ default: m.BlockchainExplorerPage })),
);
const ProfilePage = lazy(() =>
  import('./pages/ProfilePage').then((m) => ({ default: m.ProfilePage })),
);

function RouteFallback() {
  return (
    <div className="flex min-h-[50vh] items-center justify-center bg-[#FAFAFB]">
      <div className="h-7 w-7 animate-spin rounded-full border-2 border-[#E2E8F0] border-t-[#1A1A1A]" />
    </div>
  );
}

function ProtectedShell({ children }: { children: React.ReactNode }) {
  const { currentUser } = useApp();
  if (!currentUser) {
    return <Navigate to="/login" replace />;
  }
  return <AppShell>{children}</AppShell>;
}

function DashboardRouter() {
  const { currentUser } = useApp();
  if (!currentUser) return <Navigate to="/login" replace />;
  if (currentUser.role === 'entrepreneur') return <FounderDashboard />;
  if (currentUser.role === 'admin') return <AdminDashboard mode="overview" />;
  return <InvestorDashboard />;
}

function AuthGate({ children }: { children: React.ReactNode }) {
  const { currentUser } = useApp();
  if (currentUser) return <Navigate to="/dashboard" replace />;
  return <>{children}</>;
}

export function App() {
  return (
    <ErrorBoundary>
      <AppProvider>
        <BrowserRouter>
          <Suspense fallback={<RouteFallback />}>
            <Routes>
              <Route path="/" element={<LandingPage />} />
              <Route
                path="/login"
                element={
                  <AuthGate>
                    <LoginPage />
                  </AuthGate>
                }
              />
              <Route
                path="/register"
                element={
                  <AuthGate>
                    <RegisterPage />
                  </AuthGate>
                }
              />
              <Route
                path="/dashboard"
                element={
                  <ProtectedShell>
                    <DashboardRouter />
                  </ProtectedShell>
                }
              />
              <Route
                path="/startups"
                element={
                  <ProtectedShell>
                    <StartupsPage />
                  </ProtectedShell>
                }
              />
              <Route
                path="/startups/create"
                element={
                  <ProtectedShell>
                    <CreateStartupPage />
                  </ProtectedShell>
                }
              />
              <Route
                path="/startups/:startupId"
                element={
                  <ProtectedShell>
                    <StartupsPage />
                  </ProtectedShell>
                }
              />
              <Route
                path="/my-startups"
                element={
                  <ProtectedShell>
                    <CreateStartupPage listOnly />
                  </ProtectedShell>
                }
              />
              <Route
                path="/my-investments"
                element={
                  <ProtectedShell>
                    <MyInvestmentsPage />
                  </ProtectedShell>
                }
              />
              <Route
                path="/admin/queue"
                element={
                  <ProtectedShell>
                    <AdminDashboard mode="moderation" />
                  </ProtectedShell>
                }
              />
              <Route
                path="/admin/approvals"
                element={
                  <ProtectedShell>
                    <AdminStartupApprovalsPage />
                  </ProtectedShell>
                }
              />
              <Route
                path="/blockchain-explorer"
                element={
                  <ProtectedShell>
                    <BlockchainExplorerPage />
                  </ProtectedShell>
                }
              />
              <Route
                path="/profile"
                element={
                  <ProtectedShell>
                    <ProfilePage />
                  </ProtectedShell>
                }
              />
              <Route
                path="/notifications"
                element={
                  <ProtectedShell>
                    <ProfilePage />
                  </ProtectedShell>
                }
              />
              <Route path="*" element={<Navigate to="/" replace />} />
            </Routes>
          </Suspense>
        </BrowserRouter>
      </AppProvider>
    </ErrorBoundary>
  );
}

export default App;
