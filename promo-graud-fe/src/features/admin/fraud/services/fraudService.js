import axiosInstance from '../../../../lib/axiosInstance';

export const getFraudLogs = async (params = {}) => {
  const { data } = await axiosInstance.get('/fraud-logs', { params });
  return data; // PaginatedResponse<FraudLogResponse>
};

export const getFraudStats = async () => {
  const { data } = await axiosInstance.get('/fraud-logs/stats');
  return data.result; // FraudStatsResponse
};
