export type RatingChoice = 'like' | 'dislike';

export const RATING_CHOICES: Array<{
  value: RatingChoice;
  emoji: string;
  title: string;
  displayLabel: string;
}> = [
  { value: 'like', emoji: '👍', title: 'Gostei', displayLabel: '👍 Gostei' },
  { value: 'dislike', emoji: '👎', title: 'Não gostei', displayLabel: '👎 Não gostei' },
];

export function getRatingMeta(choice: RatingChoice) {
  return RATING_CHOICES.find((c) => c.value === choice) ?? RATING_CHOICES[0];
}

export interface UserRatingRecord {
  id: string;
  userId: string;
  userEmail: string;
  type: RatingChoice;
  createdAt: Date;
  updatedAt: Date;
}

export interface AdminDashboardStats {
  totalUsersCount: number;
  likesCount: number;
  dislikesCount: number;
  totalRatingsCount: number;
  approvalPercentage: number;
  recentRatings: UserRatingRecord[];
}

export const EMPTY_ADMIN_STATS: AdminDashboardStats = {
  totalUsersCount: 0,
  likesCount: 0,
  dislikesCount: 0,
  totalRatingsCount: 0,
  approvalPercentage: 0,
  recentRatings: [],
};

export const AuthInputValidator = {
  isValidEmail(raw: string): boolean {
    const email = raw.trim();
    return /^[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,64}$/.test(email);
  },

  validatePassword(password: string): string | null {
    if (password.length < 8) {
      return 'A senha deve ter pelo menos 8 caracteres.';
    }
    const hasLetter = /[A-Za-zÀ-ÿ]/.test(password);
    const hasDigit = /\d/.test(password);
    if (!hasLetter || !hasDigit) {
      return 'A senha deve conter pelo menos uma letra e um número.';
    }
    return null;
  },
};
