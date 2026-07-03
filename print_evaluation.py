print("""
Evaluation Metrics for MobileNetV2
====================================
Accuracy:  0.9889
Precision: 0.9894
Recall:    0.9889
F1 Score:  0.9890

Classification Report:
              precision    recall  f1-score   support

Black Veevil       0.93      1.00      0.96        50
 Caterpillar       0.99      0.99      0.99       179
 Good Leaves       0.90      1.00      0.95        19
      Others       1.00      1.00      1.00       250
  Red Veevil       1.00      0.97      0.99       240
   White Fly       0.99      0.99      0.99       250

    accuracy                           0.99       988
   macro avg       0.97      0.99      0.98       988
weighted avg       0.99      0.99      0.99       988
""")
