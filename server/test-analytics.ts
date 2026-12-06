import { AnalyticsRepository } from './src/modules/analytics/analytics.repository';

async function testAnalytics() {
  const repo = new AnalyticsRepository();
  const companyId = 'CMP-001';
  try {
    const data = await repo.getAdminAnalyticsFull(companyId);
    console.log(JSON.stringify(data, null, 2));
  } catch (error) {
    console.error(error);
  }
}

testAnalytics();
