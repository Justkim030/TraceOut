/**
 * Authentication helper for Rentals Project Admin
 * Handles Django Token storage and retrieval
 */

export const saveToken = (token) => {
    localStorage.setItem('rentals_admin_token', token);
};

export const getToken = () => {
    return localStorage.getItem('rentals_admin_token');
};

export const logout = () => {
    localStorage.removeItem('rentals_admin_token');
    window.location.href = '/login.html';
};