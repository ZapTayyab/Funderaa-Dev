import React from 'react';
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom';
import { AppProvider, useApp } from './context/AppContext';
import { AppShell } from './components/AppShell';
import { ErrorBoundary } from './components/ErrorBoundary';
import { LandingPage } from './pages/LandingPage';
import { LoginPage } from './pages/LoginPage';
import { RegisterPage } from './pages/RegisterPage';
import { InvestorDashboard } from './pages/InvestorDashboard';
import { FounderDashboard } from './pages/FounderDashboard';
import { AdminDashboard } from './pages/AdminDashboard';
import { StartupsPage } from './pages/StartupsPage';
import { CreateStartupPage } from './pages/CreateStartupPage';
import { MyInvestmentsPage } from './pages/MyInvestmentsPage';
import { BlockchainExplorerPage } from './pages/BlockchainExplorerPage';
import { ProfilePage } from './pages/ProfilePage';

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
  if (currentUser.role === 'admin') return <AdminDashboard />;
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
                <AdminDashboard />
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
      </BrowserRouter>
      </AppProvider>
    </ErrorBoundary>
  );
}

export default App;
