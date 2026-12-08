import React from 'react';
import { useAuthAndRatings } from './auth/useAuthAndRatings';
import { BrowserScreen } from './components/browser/BrowserScreen';
import { useBrowserViewModel } from './viewmodel/useBrowserViewModel';

export const App: React.FC = () => {
  const viewModel = useBrowserViewModel();
  const auth = useAuthAndRatings();

  return <BrowserScreen viewModel={viewModel} auth={auth} />;
};

export default App;
