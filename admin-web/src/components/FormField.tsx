import React from 'react';

interface FormFieldProps {
  label?: string;
  error?: string;
  required?: boolean;
  helperText?: string;
  className?: string;
  children: React.ReactElement;
}

export const FormField: React.FC<FormFieldProps> = ({
  label,
  error,
  required,
  helperText,
  className = '',
  children,
}) => {
  // Clone child to inject error border if applicable
  const hasError = !!error;
  const childProps = children.props as any;
  const childWithStyles = React.cloneElement(children as React.ReactElement<any>, {
    className: `input-field ${hasError ? 'border-red-500 focus:ring-red-500/30 focus:border-red-500' : ''} ${childProps.className || ''}`,
  });

  return (
    <div className={`flex flex-col gap-1.5 ${className}`}>
      {label && (
        <label className="text-sm font-medium text-slate-300 flex items-center gap-1">
          {label}
          {required && <span className="text-red-500" aria-hidden="true">*</span>}
        </label>
      )}
      
      {childWithStyles}

      {error ? (
        <span className="text-xs text-red-400 font-medium animate-fade-in">{error}</span>
      ) : (
        helperText && <span className="text-xs text-slate-500">{helperText}</span>
      )}
    </div>
  );
};
