import React, { useState } from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import {
  Bell,
  Blocks,
  Briefcase,
  CircleDollarSign,
  Home,
  LogOut,
  PieChart,
  PlusCircle,
  ShieldCheck,
  User,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { FundLiDrawer } from './FundLiDrawer';
import { FundLiIcon } from './FundLiIcon';

interface NavTab {
  label: string;
  to: string;
  icon: React.ComponentType<{ className?: string }>;
}

export const AppShell: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { currentUser, logout, unreadNotificationsCount, loginAsRole } = useApp();
  const navigate = useNavigate();
  const [chatOpen, setChatOpen] = useState(false);

  if (!currentUser) return null;

  const tabs: NavTab[] =
    currentUser.role === 'admin'
      ? [
          { label: 'Dashboard', to: '/dashboard', icon: Home },
          { label: 'Moderation', to: '/admin/queue', icon: ShieldCheck },
          { label: 'Explorer', to: '/blockchain-explorer', icon: Blocks },
          { label: 'Profile', to: '/profile', icon: User },
        ]
      : currentUser.role === 'entrepreneur'
        ? [
            { label: 'Dashboard', to: '/dashboard', icon: Home },
            { label: 'My Startups', to: '/my-startups', icon: Briefcase },
            { label: 'Raise', to: '/startups/create', icon: PlusCircle },
            { label: 'Explorer', to: '/blockchain-explorer', icon: Blocks },
            { label: 'Profile', to: '/profile', icon: User },
          ]
        : [
            { label: 'Home', to: '/dashboard', icon: Home },
            { label: 'Funding', to: '/startups', icon: CircleDollarSign },
            { label: 'Analytics', to: '/my-investments', icon: PieChart },
            { label: 'Explorer', to: '/blockchain-explorer', icon: Blocks },
            { label: 'Profile', to: '/profile', icon: User },
          ];

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  return (
    <div className="flex min-h-screen bg-[#F8FAFF] text-[#0F172A]">
      {/* Desktop Floating Rail Sidebar matching main_layout.dart */}
      <aside className="hidden lg:flex lg:w-[108px] lg:shrink-0 lg:flex-col lg:p-4">
        <div className="sticky top-4 flex h-[calc(100vh-32px)] flex-col items-center justify-between rounded-[24px] border border-[#1E293B] bg-[#0B1120] py-6 shadow-[0_8px_24px_rgba(7,9,12,0.18)]">
          <button
            type="button"
            onClick={() => navigate('/dashboard')}
            title="Funderaa Home"
            className="text-[28px] font-black tracking-tighter text-white"
          >
            F<span className="text-[#3B82F6]">.</span>
          </button>

          <nav className="flex flex-col items-center gap-6">
            {tabs.map((tab) => {
              const Icon = tab.icon;
              return (
                <NavLink
                  key={tab.to}
                  to={tab.to}
                  title={tab.label}
                  className={({ isActive }) =>
                    `group relative flex h-11 w-11 items-center justify-center rounded-xl transition ${
                      isActive
                        ? 'bg-[#3B82F6]/20 text-[#60A5FA] shadow-[0_0_14px_rgba(59,130,246,0.3)]'
                        : 'text-[#94A3B8] hover:bg-[#131C31] hover:text-white'
                    }`
                  }
                >
                  <Icon className="h-[22px] w-[22px]" />
                  <span className="pointer-events-none absolute left-14 z-50 hidden rounded-lg border border-[#1E293B] bg-[#0B1120] px-2.5 py-1 text-xs font-semibold whitespace-nowrap text-white shadow-lg group-hover:block">
                    {tab.label}
                  </span>
                </NavLink>
              );
            })}
          </nav>

          <button
            type="button"
            onClick={handleLogout}
            title="Sign Out"
            className="flex h-10 w-10 items-center justify-center rounded-xl border border-[#1E293B] bg-[#111C33] text-[#94A3B8] transition hover:border-[#3B82F6] hover:text-white"
          >
            <LogOut className="h-[18px] w-[18px]" />
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="flex min-w-0 flex-1 flex-col pb-20 lg:pb-0">
        {/* Top Utility Strip */}
        <header className="sticky top-0 z-30 border-b border-[#E2E8F0] bg-white/90 px-4 py-3 backdrop-blur-md lg:px-8">
          <div className="mx-auto flex max-w-[1360px] items-center justify-between gap-4">
            <div className="flex items-center gap-3">
              <span className="text-lg font-extrabold tracking-tight text-[#0F172A] lg:hidden">
                Funderaa<span className="text-[#3B82F6]">.</span>
              </span>
              <span className="hidden rounded-full border border-[#E2E8F0] bg-[#F8FAFC] px-3 py-1 text-[11px] font-bold tracking-wider text-[#475569] uppercase sm:inline-block">
                {currentUser.role === 'entrepreneur'
                  ? 'Founder Workspace'
                  : currentUser.role === 'admin'
                    ? 'Admin Oversight'
                    : 'Investor Portal'}
              </span>
            </div>

            <div className="flex items-center gap-2.5">
              {/* Role Switcher for quick testing */}
              <div className="hidden items-center gap-1 rounded-full border border-[#E2E8F0] bg-[#F8FAFC] p-1 sm:flex">
                {(
                  [
                    { id: 'investor', label: 'Investor' },
                    { id: 'entrepreneur', label: 'Founder' },
                    { id: 'admin', label: 'Admin' },
                  ] as const
                ).map((r) => (
                  <button
                    key={r.id}
                    type="button"
                    onClick={() => {
                      loginAsRole(r.id);
                      navigate('/dashboard');
                    }}
                    className={`rounded-full px-2.5 py-1 text-[11px] font-semibold transition ${
                      currentUser.role === r.id
                        ? 'bg-[#1A73E8] text-white shadow-xs'
                        : 'text-[#64748B] hover:text-[#0F172A]'
                    }`}
                  >
                    {r.label}
                  </button>
                ))}
              </div>

              <button
                type="button"
                onClick={() => navigate('/notifications')}
                className="relative flex h-9.5 w-9.5 items-center justify-center rounded-xl border border-[#E2E8F0] bg-white text-[#475569] transition hover:border-[#1A73E8] hover:text-[#1A73E8]"
                title="Notifications"
              >
                <Bell className="h-4.5 w-4.5" />
                {unreadNotificationsCount > 0 && (
                  <span className="absolute -top-1 -right-1 flex h-4.5 min-w-4.5 items-center justify-center rounded-full bg-[#EF4444] px-1 text-[10px] font-bold text-white">
                    {unreadNotificationsCount}
                  </span>
                )}
              </button>

              <button
                type="button"
                onClick={() => navigate('/profile')}
                className="flex items-center gap-2 rounded-xl border border-[#E2E8F0] bg-white py-1 pr-3 pl-1.5 transition hover:border-[#1A73E8]"
              >
                <span className="flex h-7 w-7 items-center justify-center rounded-lg bg-gradient-to-br from-[#1A73E8] to-[#00B4D8] text-xs font-extrabold text-white">
                  {currentUser.displayName.trim()[0]?.toUpperCase() || 'U'}
                </span>
                <span className="hidden text-xs font-semibold text-[#0F172A] md:inline">
                  {currentUser.displayName}
                </span>
              </button>
            </div>
          </div>
        </header>

        <main className="mx-auto w-full max-w-[1360px] flex-1 px-4 py-6 lg:px-8 lg:py-8">
          {children}
        </main>
      </div>

      {/* Mobile Bottom Navigation */}
      <nav className="fixed inset-x-0 bottom-0 z-30 flex h-16 items-center border-t border-[#E2E8F0] bg-white px-2 lg:hidden">
        {tabs.map((tab) => {
          const Icon = tab.icon;
          return (
            <NavLink
              key={tab.to}
              to={tab.to}
              className={({ isActive }) =>
                `flex flex-1 flex-col items-center justify-center gap-1 py-1 text-[11px] font-semibold ${
                  isActive ? 'text-[#1A73E8]' : 'text-[#94A3B8]'
                }`
              }
            >
              <Icon className="h-5 w-5" />
              <span>{tab.label}</span>
            </NavLink>
          );
        })}
      </nav>

      {/* Floating FundLi AI Assistant Button */}
      <div className="fixed right-5 bottom-20 z-40 lg:bottom-6">
        <button
          type="button"
          onClick={() => setChatOpen(true)}
          title="Ask FundLi AI"
          className="group relative flex h-16 w-16 items-center justify-center rounded-full bg-transparent transition duration-200 hover:scale-105 focus:outline-none"
        >
          <FundLiIcon
            size={56}
            interactive
            detectionRadius={90}
            variant="light"
            className="drop-shadow-[0_6px_14px_rgba(56,189,248,0.28)]"
          />
        </button>
      </div>

      <FundLiDrawer open={chatOpen} onClose={() => setChatOpen(false)} />
    </div>
  );
};
