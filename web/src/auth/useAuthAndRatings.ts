import { useCallback, useEffect, useRef, useState } from 'react';
import type { Session } from '@supabase/supabase-js';
import {
  type AdminDashboardStats,
  AuthInputValidator,
  EMPTY_ADMIN_STATS,
  getRatingMeta,
  type RatingChoice,
  type UserRatingRecord,
} from './authModels';
import { getSupabaseBootstrap, setStoredRuntimePublishableKey } from './supabaseBootstrap';

interface UserRatingRow {
  id: string;
  user_id: string;
  rating: string;
  created_at: string;
  updated_at: string;
}

interface AdminSummaryResponse {
  total_users: number;
  likes_count: number;
  dislikes_count: number;
  total_ratings: number;
  approval_percentage: number;
}

interface AdminRatingHistoryRow {
  id: string;
  user_id: string;
  user_email: string;
  rating: string;
  created_at: string;
  updated_at: string;
}

function mapSupabaseAuthError(error: unknown): string {
  const msg = error instanceof Error ? error.message : String(error ?? '');
  const lower = msg.toLowerCase();

  if (lower.includes('invalid login credentials')) {
    return 'E-mail ou senha incorretos.';
  }
  if (lower.includes('email not confirmed')) {
    return 'Confirme seu e-mail através do link enviado antes de fazer login.';
  }
  if (lower.includes('user already registered') || lower.includes('already been registered')) {
    return 'Este e-mail já está cadastrado em outra conta.';
  }
  if (lower.includes('password should be at least') || lower.includes('weak password')) {
    return 'Senha fraca. Use pelo menos 8 caracteres com letras e números.';
  }
  if (lower.includes('invalid email') || lower.includes('unable to validate email')) {
    return 'O formato do e-mail é inválido.';
  }
  if (lower.includes('rate limit') || lower.includes('too many requests')) {
    return 'Muitas tentativas. Aguarde alguns instantes e tente novamente.';
  }
  if (lower.includes('network') || lower.includes('fetch') || lower.includes('offline')) {
    return 'Sem conexão com a internet. Verifique sua rede.';
  }
  return `Erro de autenticação: ${msg}`;
}

function mapPostgrestError(error: unknown): string {
  const msg = error instanceof Error ? error.message : String(error ?? '');
  const lower = msg.toLowerCase();
  if (lower.includes('row-level security') || lower.includes('42501') || lower.includes('permission denied')) {
    return 'Operação bloqueada pelas regras de segurança do servidor.';
  }
  return msg;
}

export function useAuthAndRatings() {
  const [bootstrapVersion, setBootstrapVersion] = useState(0);
  const bootstrap = getSupabaseBootstrap();

  const [isCheckingInitialSession, setIsCheckingInitialSession] = useState(bootstrap.isConfigured);
  const [currentUserId, setCurrentUserId] = useState<string | null>(null);
  const [currentUserEmail, setCurrentUserEmail] = useState<string | null>(null);
  const [isAuthenticated, setIsAuthenticated] = useState(false);
  const [isAdminAuthorized, setIsAdminAuthorized] = useState(false);
  const [isPasswordRecoveryMode, setIsPasswordRecoveryMode] = useState(false);

  const [myRating, setMyRating] = useState<UserRatingRecord | null>(null);
  const [adminStats, setAdminStats] = useState<AdminDashboardStats>(EMPTY_ADMIN_STATS);

  const [isLoadingAuth, setIsLoadingAuth] = useState(false);
  const [isSavingRating, setIsSavingRating] = useState(false);
  const [isLoadingAdmin, setIsLoadingAdmin] = useState(false);

  const [authErrorMessage, setAuthErrorMessage] = useState<string | null>(null);
  const [authInfoMessage, setAuthInfoMessage] = useState<string | null>(null);
  const [passwordResetMessage, setPasswordResetMessage] = useState<string | null>(null);
  const [adminErrorMessage, setAdminErrorMessage] = useState<string | null>(null);
  const [ratingFeedbackMessage, setRatingFeedbackMessage] = useState<string | null>(null);

  const activeUserIdRef = useRef<string | null>(null);
  const currentUserEmailRef = useRef<string | null>(null);
  const isAdminRef = useRef<boolean>(false);

  const clearAuthenticatedState = useCallback(() => {
    activeUserIdRef.current = null;
    currentUserEmailRef.current = null;
    isAdminRef.current = false;
    setCurrentUserId(null);
    setCurrentUserEmail(null);
    setIsAuthenticated(false);
    setIsAdminAuthorized(false);
    setIsPasswordRecoveryMode(false);
    setMyRating(null);
    setAdminStats(EMPTY_ADMIN_STATS);
  }, []);

  const fetchAdminDashboardData = useCallback(async () => {
    const sb = getSupabaseBootstrap();
    if (!sb.isConfigured || !sb.client || !activeUserIdRef.current) {
      isAdminRef.current = false;
      setIsAdminAuthorized(false);
      setAdminStats(EMPTY_ADMIN_STATS);
      return;
    }

    setIsLoadingAdmin(true);
    setAdminErrorMessage(null);

    try {
      const { data: summaryData, error: summaryError } = await sb.client.rpc('get_admin_dashboard_summary');
      if (summaryError) throw summaryError;

      const { data: historyData, error: historyError } = await sb.client.rpc('get_admin_ratings_history', {
        limit_count: 100,
      });
      if (historyError) throw historyError;

      if (!summaryData || typeof summaryData !== 'object' || Array.isArray(summaryData)) {
        throw new Error('Resposta administrativa inválida do servidor.');
      }
      const summary = summaryData as AdminSummaryResponse;
      const historyRows = Array.isArray(historyData) ? (historyData as AdminRatingHistoryRow[]) : [];

      const records: UserRatingRecord[] = historyRows
        .filter((row) => row.rating === 'like' || row.rating === 'dislike')
        .map((row) => ({
          id: row.id.toLowerCase(),
          userId: row.user_id.toLowerCase(),
          userEmail: row.user_email,
          type: row.rating as RatingChoice,
          createdAt: new Date(row.created_at),
          updatedAt: new Date(row.updated_at),
        }));

      isAdminRef.current = true;
      setIsAdminAuthorized(true);
      setAdminStats({
        totalUsersCount: summary.total_users ?? 0,
        likesCount: summary.likes_count ?? 0,
        dislikesCount: summary.dislikes_count ?? 0,
        totalRatingsCount: summary.total_ratings ?? 0,
        approvalPercentage: summary.approval_percentage ?? 0,
        recentRatings: records,
      });
    } catch (error) {
      const msg = error instanceof Error ? error.message.toLowerCase() : String(error).toLowerCase();
      if (msg.includes('acesso negado') || msg.includes('42501') || msg.includes('permission')) {
        isAdminRef.current = false;
        setIsAdminAuthorized(false);
        setAdminStats(EMPTY_ADMIN_STATS);
        setAdminErrorMessage('Acesso negado pelo servidor: esta conta não possui permissão administrativa.');
      } else {
        setAdminErrorMessage(`Não foi possível carregar os dados do painel: ${mapPostgrestError(error)}`);
      }
    } finally {
      setIsLoadingAdmin(false);
    }
  }, []);

  const refreshAdminAuthorization = useCallback(async () => {
    setAdminErrorMessage(null);
    const sb = getSupabaseBootstrap();
    if (!sb.isConfigured || !sb.client || !activeUserIdRef.current) {
      isAdminRef.current = false;
      setIsAdminAuthorized(false);
      setAdminStats(EMPTY_ADMIN_STATS);
      return;
    }

    try {
      const { data, error } = await sb.client.rpc('is_current_user_admin');
      if (error) throw error;
      const authorized = Boolean(data);
      isAdminRef.current = authorized;
      setIsAdminAuthorized(authorized);
      if (authorized) {
        await fetchAdminDashboardData();
      } else {
        setAdminStats(EMPTY_ADMIN_STATS);
      }
    } catch {
      isAdminRef.current = false;
      setIsAdminAuthorized(false);
      setAdminStats(EMPTY_ADMIN_STATS);
    }
  }, [fetchAdminDashboardData]);

  const fetchMyRating = useCallback(async (userId?: string) => {
    const sb = getSupabaseBootstrap();
    const targetId = userId ?? activeUserIdRef.current;
    if (!sb.isConfigured || !sb.client || !targetId) {
      setMyRating(null);
      return;
    }

    try {
      const { data, error } = await sb.client
        .from('user_ratings')
        .select('*')
        .eq('user_id', targetId.toLowerCase())
        .limit(1);

      if (error) throw error;
      const row = (data as UserRatingRow[] | null)?.[0];
      if (row && (row.rating === 'like' || row.rating === 'dislike')) {
        setMyRating({
          id: row.id.toLowerCase(),
          userId: row.user_id.toLowerCase(),
          userEmail: currentUserEmailRef.current ?? '',
          type: row.rating,
          createdAt: new Date(row.created_at),
          updatedAt: new Date(row.updated_at),
        });
      } else {
        setMyRating(null);
      }
    } catch {
      // ignore transient fetch errors
    }
  }, []);

  const applyAuthenticatedSession = useCallback(
    async (session: Session) => {
      const uid = session.user.id.toLowerCase();
      const email = session.user.email ?? null;
      const userChanged = activeUserIdRef.current !== uid;

      activeUserIdRef.current = uid;
      currentUserEmailRef.current = email;
      setCurrentUserId(uid);
      setCurrentUserEmail(email);
      setIsAuthenticated(true);

      if (userChanged) {
        await fetchMyRating(uid);
      } else {
        await fetchMyRating(uid);
      }
      await refreshAdminAuthorization();
    },
    [fetchMyRating, refreshAdminAuthorization]
  );

  useEffect(() => {
    const sb = getSupabaseBootstrap();
    if (!sb.isConfigured || !sb.client) {
      setIsCheckingInitialSession(false);
      return;
    }

    let mounted = true;

    sb.client.auth
      .getSession()
      .then(async ({ data }) => {
        if (!mounted) return;
        if (data.session) {
          await applyAuthenticatedSession(data.session);
        } else {
          clearAuthenticatedState();
        }
        if (mounted) setIsCheckingInitialSession(false);
      })
      .catch(() => {
        if (mounted) {
          clearAuthenticatedState();
          setIsCheckingInitialSession(false);
        }
      });

    const { data: listener } = sb.client.auth.onAuthStateChange(async (event, session) => {
      if (!mounted) return;
      if (event === 'PASSWORD_RECOVERY') {
        if (session) {
          await applyAuthenticatedSession(session);
        }
        setIsPasswordRecoveryMode(true);
        setPasswordResetMessage('Link de recuperação validado. Defina sua nova senha em Minha Conta.');
        setIsCheckingInitialSession(false);
        return;
      }
      if (event === 'SIGNED_OUT' || !session) {
        clearAuthenticatedState();
        setIsCheckingInitialSession(false);
        return;
      }
      if (session) {
        await applyAuthenticatedSession(session);
        setIsCheckingInitialSession(false);
      }
    });

    return () => {
      mounted = false;
      listener.subscription.unsubscribe();
    };
  }, [bootstrapVersion, applyAuthenticatedSession, clearAuthenticatedState]);

  const configurePublishableKey = useCallback((rawKey: string): string | null => {
    const res = setStoredRuntimePublishableKey(rawKey);
    if (!res.ok) {
      return res.error ?? 'Chave inválida.';
    }
    getSupabaseBootstrap(true);
    setBootstrapVersion((v) => v + 1);
    return null;
  }, []);

  const clearAuthMessages = useCallback(() => {
    setAuthErrorMessage(null);
    setAuthInfoMessage(null);
    setPasswordResetMessage(null);
  }, []);

  const signUp = useCallback(
    async (rawEmail: string, password: string, confirmPassword: string): Promise<boolean> => {
      setAuthErrorMessage(null);
      setAuthInfoMessage(null);
      setPasswordResetMessage(null);

      const sb = getSupabaseBootstrap();
      if (!sb.isConfigured || !sb.client) {
        setAuthErrorMessage(sb.configurationError ?? 'Supabase não configurado.');
        return false;
      }

      const email = rawEmail.trim().toLowerCase();
      if (!AuthInputValidator.isValidEmail(email)) {
        setAuthErrorMessage('Informe um endereço de e-mail válido.');
        return false;
      }
      const pwdProblem = AuthInputValidator.validatePassword(password);
      if (pwdProblem) {
        setAuthErrorMessage(pwdProblem);
        return false;
      }
      if (password !== confirmPassword) {
        setAuthErrorMessage('As senhas não coincidem.');
        return false;
      }

      setIsLoadingAuth(true);
      try {
        const { data, error } = await sb.client.auth.signUp({ email, password });
        if (error) throw error;
        if (data.session) {
          await applyAuthenticatedSession(data.session);
          return true;
        }
        setAuthInfoMessage(
          `Conta criada para ${email}! Verifique sua caixa de entrada e confirme seu e-mail antes de entrar.`
        );
        return false;
      } catch (error) {
        setAuthErrorMessage(mapSupabaseAuthError(error));
        return false;
      } finally {
        setIsLoadingAuth(false);
      }
    },
    [applyAuthenticatedSession]
  );

  const signIn = useCallback(
    async (rawEmail: string, password: string): Promise<boolean> => {
      setAuthErrorMessage(null);
      setAuthInfoMessage(null);
      setPasswordResetMessage(null);

      const sb = getSupabaseBootstrap();
      if (!sb.isConfigured || !sb.client) {
        setAuthErrorMessage(sb.configurationError ?? 'Supabase não configurado.');
        return false;
      }

      const email = rawEmail.trim().toLowerCase();
      if (!AuthInputValidator.isValidEmail(email)) {
        setAuthErrorMessage('Informe um endereço de e-mail válido.');
        return false;
      }
      if (!password) {
        setAuthErrorMessage('Informe sua senha.');
        return false;
      }

      setIsLoadingAuth(true);
      try {
        const { data, error } = await sb.client.auth.signInWithPassword({ email, password });
        if (error) throw error;
        if (data.session) {
          await applyAuthenticatedSession(data.session);
          return true;
        }
        return false;
      } catch (error) {
        setAuthErrorMessage(mapSupabaseAuthError(error));
        return false;
      } finally {
        setIsLoadingAuth(false);
      }
    },
    [applyAuthenticatedSession]
  );

  const sendPasswordReset = useCallback(async (rawEmail: string): Promise<boolean> => {
    setAuthErrorMessage(null);
    setAuthInfoMessage(null);
    setPasswordResetMessage(null);

    const sb = getSupabaseBootstrap();
    if (!sb.isConfigured || !sb.client) {
      setAuthErrorMessage(sb.configurationError ?? 'Supabase não configurado.');
      return false;
    }

    const email = rawEmail.trim().toLowerCase();
    if (!AuthInputValidator.isValidEmail(email)) {
      setAuthErrorMessage('Digite um e-mail válido para recuperar a senha.');
      return false;
    }

    setIsLoadingAuth(true);
    try {
      const { error } = await sb.client.auth.resetPasswordForEmail(email, {
        redirectTo: window.location.origin,
      });
      if (error) throw error;
      setPasswordResetMessage(`Enviamos um link de recuperação de senha para ${email}.`);
      return true;
    } catch (error) {
      setAuthErrorMessage(mapSupabaseAuthError(error));
      return false;
    } finally {
      setIsLoadingAuth(false);
    }
  }, []);

  const signOut = useCallback(async () => {
    setAuthErrorMessage(null);
    setAuthInfoMessage(null);
    setPasswordResetMessage(null);
    setRatingFeedbackMessage(null);
    setAdminErrorMessage(null);

    const sb = getSupabaseBootstrap();
    if (sb.isConfigured && sb.client) {
      try {
        await sb.client.auth.signOut({ scope: 'local' });
      } catch {
        // ignore
      }
    }
    clearAuthenticatedState();
  }, [clearAuthenticatedState]);

  const submitRating = useCallback(
    async (choice: RatingChoice): Promise<boolean> => {
      setRatingFeedbackMessage(null);

      const sb = getSupabaseBootstrap();
      if (!sb.isConfigured || !sb.client) {
        setRatingFeedbackMessage(sb.configurationError ?? 'Supabase não configurado.');
        return false;
      }
      const uid = activeUserIdRef.current;
      if (!uid) return false;

      const hadExistingRating = myRating !== null;
      setIsSavingRating(true);
      try {
        const { data, error } = await sb.client
          .from('user_ratings')
          .upsert({ user_id: uid, rating: choice }, { onConflict: 'user_id' })
          .select();

        if (error) throw error;
        const saved = (data as UserRatingRow[] | null)?.[0];
        if (saved && (saved.rating === 'like' || saved.rating === 'dislike')) {
          setMyRating({
            id: saved.id.toLowerCase(),
            userId: saved.user_id.toLowerCase(),
            userEmail: currentUserEmailRef.current ?? '',
            type: saved.rating,
            createdAt: new Date(saved.created_at),
            updatedAt: new Date(saved.updated_at),
          });
        }
        const meta = getRatingMeta(choice);
        setRatingFeedbackMessage(
          hadExistingRating
            ? `Avaliação atualizada: ${meta.displayLabel}`
            : `Avaliação registrada: ${meta.displayLabel}`
        );

        if (isAdminRef.current) {
          await fetchAdminDashboardData();
        }
        return true;
      } catch (error) {
        setRatingFeedbackMessage(`Não foi possível salvar sua avaliação: ${mapPostgrestError(error)}`);
        return false;
      } finally {
        setIsSavingRating(false);
      }
    },
    [fetchAdminDashboardData, myRating]
  );

  const updateRecoveredPassword = useCallback(
    async (newPassword: string, confirmPassword: string): Promise<boolean> => {
      setAuthErrorMessage(null);
      setPasswordResetMessage(null);

      const sb = getSupabaseBootstrap();
      if (!sb.isConfigured || !sb.client) {
        setAuthErrorMessage(sb.configurationError ?? 'Supabase não configurado.');
        return false;
      }
      const pwdProblem = AuthInputValidator.validatePassword(newPassword);
      if (pwdProblem) {
        setAuthErrorMessage(pwdProblem);
        return false;
      }
      if (newPassword !== confirmPassword) {
        setAuthErrorMessage('As senhas não coincidem.');
        return false;
      }

      setIsLoadingAuth(true);
      try {
        const { error } = await sb.client.auth.updateUser({ password: newPassword });
        if (error) throw error;
        setIsPasswordRecoveryMode(false);
        setPasswordResetMessage('Nova senha salva com sucesso.');
        return true;
      } catch (error) {
        setAuthErrorMessage(mapSupabaseAuthError(error));
        return false;
      } finally {
        setIsLoadingAuth(false);
      }
    },
    []
  );

  return {
    isSupabaseConfigured: bootstrap.isConfigured,
    configurationMessage: bootstrap.configurationError,
    supabaseUrl: bootstrap.url,
    isCheckingInitialSession,
    currentUserId,
    currentUserEmail,
    isAuthenticated,
    isAdminAuthorized,
    isPasswordRecoveryMode,
    myRating,
    adminStats,
    isLoadingAuth,
    isSavingRating,
    isLoadingAdmin,
    authErrorMessage,
    authInfoMessage,
    passwordResetMessage,
    adminErrorMessage,
    ratingFeedbackMessage,
    configurePublishableKey,
    clearAuthMessages,
    signUp,
    signIn,
    sendPasswordReset,
    updateRecoveredPassword,
    signOut,
    submitRating,
    refreshAdminAuthorization,
    fetchAdminDashboardData,
  };
}

export type AuthAndRatingsController = ReturnType<typeof useAuthAndRatings>;
